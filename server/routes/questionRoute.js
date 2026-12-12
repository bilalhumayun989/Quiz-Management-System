const express = require("express");
const crypto = require("crypto");
const router = express.Router();
const openai = require("../config/gen"); // OpenAI instance
const auth = require("../middleware/auth");
const { pool } = require("../config/db");
const User = require("../models/User");

const QUIZ_TOKEN_COST = 25;

const DIFFICULTIES = ["Beginner", "Intermediate", "Advanced"];

function buildQuestionPrompt(topic, difficulty, count, exclude = []) {
  const guidance = {
    Beginner: "Use common foundational concepts, plain wording, and straightforward recall. Avoid obscure facts and trick questions.",
    Intermediate: "Use a balanced mix of foundational knowledge and application. Questions should require understanding, but no specialist knowledge.",
    Advanced: "Use detailed concepts, multi-step reasoning, and challenging plausible distractors. Assume strong familiarity with the topic, while keeping each question unambiguous.",
  }[difficulty];

  return `
Generate ${count} multiple-choice questions about "${topic}" at ${difficulty} difficulty.
Difficulty guidance: ${guidance}
Each question must include 1 correct answer and 3 wrong options.

Return ONLY valid JSON in the following format:
[
  {
    "question": "What is ...?",
    "options": ["A", "B", "C", "D"],
    "answer": "A"
  }
]${exclude.length ? `\n\nEnsure all questions are unique and different from this list:\n${JSON.stringify(exclude, null, 2)}` : ""}
`;
}

async function chargeAndCreateSession(userId, topic, difficulty, questions) {
  const client = await pool.connect();
  const sessionId = crypto.randomUUID();
  try {
    await client.query("BEGIN");
    await client.query(
      `UPDATE users SET token_balance = CASE WHEN (is_premium OR premium_lifetime OR premium_expires_at > NOW()) THEN 125 ELSE 50 END,
       token_refresh_date = (NOW() AT TIME ZONE 'UTC')::DATE
       WHERE id = $1 AND token_refresh_date < (NOW() AT TIME ZONE 'UTC')::DATE`,
      [userId],
    );
    const { rows } = await client.query(
      `UPDATE users SET token_balance = token_balance - $1
       WHERE id = $2 AND token_balance >= $1
       RETURNING token_balance`,
      [QUIZ_TOKEN_COST, userId],
    );
    if (!rows.length) {
      const error = new Error("You need 25 tokens to generate a quiz.");
      error.code = "INSUFFICIENT_TOKENS";
      throw error;
    }
    await client.query(
      `INSERT INTO quiz_sessions (id, user_id, topic, difficulty, questions, token_cost)
       VALUES ($1, $2, $3, $4, $5::jsonb, $6)`,
      [sessionId, userId, topic, difficulty, JSON.stringify(questions), QUIZ_TOKEN_COST],
    );
    await client.query("COMMIT");
    return { sessionId, tokenBalance: Number(rows[0].token_balance) };
  } catch (error) {
    await client.query("ROLLBACK").catch(() => {});
    throw error;
  } finally {
    client.release();
  }
}

async function hasQuizTokens(userId) {
  const tokenBalance = await User.refreshDailyTokens(userId);
  return tokenBalance !== null && tokenBalance >= QUIZ_TOKEN_COST;
}

router.post("/", auth, async (req, res) => {
  const { topic } = req.body;
  const difficulty = DIFFICULTIES.find(
    (level) => level.toLowerCase() === String(req.body.difficulty || "Intermediate").trim().toLowerCase()
  );

  if (!topic) {
    return res.status(400).json({ error: "Topic is required" });
  }
  if (!difficulty) {
    return res.status(400).json({ error: `Difficulty must be one of: ${DIFFICULTIES.join(", ")}` });
  }

  try {
    if (!(await hasQuizTokens(req.user.id))) {
      return res.status(402).json({ error: "You need 25 tokens to generate a quiz.", code: "INSUFFICIENT_TOKENS" });
    }
    const completion = await openai.chat.completions.create({
      model: "gpt-4o-mini",
      messages: [{ role: "user", content: buildQuestionPrompt(topic, difficulty, 10) }],
      temperature: 0.7,
    });

    const text = completion.choices[0].message.content;

    // Extract JSON safely
    const jsonStart = text.indexOf("[");
    const jsonEnd = text.lastIndexOf("]") + 1;
    const jsonString = text.slice(jsonStart, jsonEnd);

    const questions = JSON.parse(jsonString);
    if (!Array.isArray(questions) || questions.length !== 10) {
      return res.status(502).json({ error: "Could not generate a complete 10-question quiz. Please retry." });
    }
    const session = await chargeAndCreateSession(req.user.id, topic, difficulty, questions);
    res.json({ questions, difficulty, ...session });
  } catch (err) {
    if (err.code === "INSUFFICIENT_TOKENS") {
      return res.status(402).json({ error: err.message, code: err.code });
    }
    console.error("OpenAI Error:", err);
    res.status(500).json({ error: "Failed to generate questions" });
  }
});

router.post("/more", auth, async (req, res) => {
  const { topic } = req.body;
  const exclude = Array.isArray(req.body.exclude) ? req.body.exclude : [];
  const difficulty = DIFFICULTIES.find(
    (level) => level.toLowerCase() === String(req.body.difficulty || "Intermediate").trim().toLowerCase()
  );

  if (!topic) {
    return res.status(400).json({ error: "Topic is required" });
  }
  if (!difficulty) {
    return res.status(400).json({ error: `Difficulty must be one of: ${DIFFICULTIES.join(", ")}` });
  }

  try {
    if (!(await hasQuizTokens(req.user.id))) {
      return res.status(402).json({ error: "You need 25 tokens to generate a quiz.", code: "INSUFFICIENT_TOKENS" });
    }
    const completion = await openai.chat.completions.create({
      model: "gpt-4o-mini",
      messages: [{ role: "user", content: buildQuestionPrompt(topic, difficulty, 15, exclude) }],
      temperature: 0.7,
    });

    const text = completion.choices[0].message.content;

    const jsonStart = text.indexOf("[");
    const jsonEnd = text.lastIndexOf("]") + 1;
    const jsonString = text.slice(jsonStart, jsonEnd);

    let newQuestions = JSON.parse(jsonString);

    // Server-side safety filter
    newQuestions = newQuestions.filter(
      (q) => !exclude.includes(q.question.trim())
    );

    const questions = newQuestions.slice(0, 10);
    if (questions.length !== 10) {
      return res.status(502).json({ error: "Could not generate 10 new questions. Please retry." });
    }
    const session = await chargeAndCreateSession(req.user.id, topic, difficulty, questions);
    res.json({ questions, difficulty, ...session });
  } catch (err) {
    if (err.code === "INSUFFICIENT_TOKENS") {
      return res.status(402).json({ error: err.message, code: err.code });
    }
    console.error("OpenAI Error:", err);
    res.status(500).json({ error: "Failed to generate new questions" });
  }
});

module.exports = router;
