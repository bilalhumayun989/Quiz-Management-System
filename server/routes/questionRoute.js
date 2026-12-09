const express = require("express");
const router = express.Router();
const openai = require("../config/gen"); // OpenAI instance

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

router.post("/", async (req, res) => {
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

    res.json({ questions, difficulty });
  } catch (err) {
    console.error("OpenAI Error:", err);
    res.status(500).json({ error: "Failed to generate questions" });
  }
});

router.post("/more", async (req, res) => {
  const { topic, exclude = [] } = req.body;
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

    res.json({ questions: newQuestions.slice(0, 10), difficulty });
  } catch (err) {
    console.error("OpenAI Error:", err);
    res.status(500).json({ error: "Failed to generate new questions" });
  }
});

module.exports = router;
