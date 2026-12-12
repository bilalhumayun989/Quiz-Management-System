const express = require('express');
const router = express.Router();
const QuizResult = require('../models/QuizResult');
const auth = require('../middleware/auth');
const { pool } = require('../config/db');

router.post('/complete', auth, async (req, res) => {
  const sessionId = String(req.body.sessionId || '');
  const answers = req.body.answers;
  if (!/^[0-9a-f-]{36}$/i.test(sessionId) || !Array.isArray(answers)) {
    return res.status(400).json({ message: 'A valid quiz session and answer list are required.' });
  }

  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const { rows } = await client.query(
      'SELECT * FROM quiz_sessions WHERE id = $1 AND user_id = $2 FOR UPDATE',
      [sessionId, req.user.id],
    );
    const session = rows[0];
    if (!session) {
      await client.query('ROLLBACK');
      return res.status(404).json({ message: 'Quiz session not found.' });
    }

    await client.query(
      `UPDATE users SET token_balance = CASE WHEN (is_premium OR premium_lifetime OR premium_expires_at > NOW()) THEN 125 ELSE 50 END,
       token_refresh_date = (NOW() AT TIME ZONE 'UTC')::DATE
       WHERE id = $1 AND token_refresh_date < (NOW() AT TIME ZONE 'UTC')::DATE`,
      [req.user.id],
    );
    const { rows: userRows } = await client.query(
      'SELECT token_balance FROM users WHERE id = $1',
      [req.user.id],
    );
    if (session.completed) {
      await client.query('COMMIT');
      return res.json({
        tokenBalance: Number(userRows[0].token_balance),
        score: Number(session.correct_count),
        total: session.questions.length,
        tokenCost: session.token_cost,
        tokenRefund: session.token_refund,
        perfect: session.token_refund > 0,
      });
    }

    const questions = session.questions;
    if (!Array.isArray(questions) || answers.length !== questions.length) {
      await client.query('ROLLBACK');
      return res.status(400).json({ message: 'The answer list does not match this quiz.' });
    }

    const correctCount = questions.reduce((count, question, index) => {
      const selected = answers[index];
      if (selected == null) return count;
      const options = Array.isArray(question.options) ? question.options : [];
      const correctIndex = 'ABCD'.indexOf(String(question.answer || '').trim().toUpperCase());
      const isCorrect = correctIndex >= 0 && correctIndex < options.length
        ? String(options[correctIndex]) === String(selected)
        : String(question.answer || '').trim().toLowerCase() === String(selected).trim().toLowerCase();
      return count + (isCorrect ? 1 : 0);
    }, 0);
    const tokenRefund = questions.length === 10 && correctCount === 10 ? 13 : 0;

    const { rows: updatedUsers } = await client.query(
      'UPDATE users SET token_balance = token_balance + $1 WHERE id = $2 RETURNING token_balance',
      [tokenRefund, req.user.id],
    );
    await client.query(
      `UPDATE quiz_sessions SET completed = TRUE, correct_count = $1,
       token_refund = $2, completed_at = NOW() WHERE id = $3`,
      [correctCount, tokenRefund, sessionId],
    );
    await client.query('COMMIT');
    return res.json({
      tokenBalance: Number(updatedUsers[0].token_balance),
      score: correctCount,
      total: questions.length,
      tokenCost: session.token_cost,
      tokenRefund,
      perfect: tokenRefund > 0,
    });
  } catch (error) {
    await client.query('ROLLBACK').catch(() => {});
    console.error('Quiz token settlement failed:', error.message);
    return res.status(500).json({ message: 'Could not update your token balance.' });
  } finally {
    client.release();
  }
});

router.post('/submit', async (req, res) => {
  try {
    const { userId, topic, score, totalQuestions, correctAnswers, wrongAnswers } = req.body;
     console.log(userId , topic)
    await QuizResult.create({
      userId,
      topic,
      score,
      totalQuestions,
      correctAnswers,
      wrongAnswers,
    });

    res.status(201).json({ message: 'Result saved successfully' });
  } catch (err) {
    res.status(500).json({ error: 'Failed to save result' });
  }
});

router.get('/results/:userId', async (req, res) => {
  try {
    const { userId } = req.params;
    const results = await QuizResult.findByUserId(userId, 'DESC'); // Latest first
    res.status(200).json(results);
  } catch (err) {
    res.status(500).json({ error: 'Failed to fetch results' });
  }
});
router.get('/all-results', async (req, res) => {
  try {
    const results = await QuizResult.findAll();
    res.status(200).json(results);
  } catch (err) {
    res.status(500).json({ error: 'Failed to fetch all results' });
  }
});

// GET /api/result/dashboard-stats/:userId
// Returns aggregated stats for the dashboard overview
router.get('/dashboard-stats/:userId', async (req, res) => {
  try {
    const { userId } = req.params;
    const results = await QuizResult.findByUserId(userId, 'ASC');

    if (results.length === 0) {
      return res.status(200).json({
        totalQuizzes: 0,
        avgScore: 0,
        bestScore: 0,
        totalCorrect: 0,
        totalWrong: 0,
        bestTopic: null,
        topicStats: [],
        recentTrend: [],
        scoreDistribution: [],
      });
    }

    const totalQuizzes = results.length;
    const totalCorrect = results.reduce((s, r) => s + (Array.isArray(r.correctAnswers) ? r.correctAnswers.length : 0), 0);
    const totalWrong = results.reduce((s, r) => s + (Array.isArray(r.wrongAnswers) ? r.wrongAnswers.length : 0), 0);
    const avgScore = (results.reduce((s, r) => s + (r.totalQuestions > 0 ? (r.score / r.totalQuestions) * 100 : 0), 0) / totalQuizzes).toFixed(1);
    const bestScore = Math.max(...results.map(r => r.totalQuestions > 0 ? ((r.score / r.totalQuestions) * 100) : 0)).toFixed(1);

    // Per-topic aggregation
    const topicMap = {};
    results.forEach(r => {
      const t = (r.topic || 'Unknown').toLowerCase();
      if (!topicMap[t]) topicMap[t] = { topic: r.topic || 'Unknown', quizzes: 0, totalPct: 0, best: 0 };
      const pct = r.totalQuestions > 0 ? (r.score / r.totalQuestions) * 100 : 0;
      topicMap[t].quizzes += 1;
      topicMap[t].totalPct += pct;
      if (pct > topicMap[t].best) topicMap[t].best = pct;
    });

    const topicStats = Object.values(topicMap).map(t => ({
      topic: t.topic,
      quizzes: t.quizzes,
      avgPct: parseFloat((t.totalPct / t.quizzes).toFixed(1)),
      best: parseFloat(t.best.toFixed(1)),
    })).sort((a, b) => b.avgPct - a.avgPct);

    const bestTopic = topicStats[0]?.topic || null;

    // Last 10 quizzes for trend line
    const recentTrend = results.slice(-10).map((r, i) => ({
      quiz: i + 1,
      score: r.totalQuestions > 0 ? parseFloat(((r.score / r.totalQuestions) * 100).toFixed(1)) : 0,
      topic: r.topic,
      date: new Date(r.createdAt).toLocaleDateString(),
    }));

    // Score distribution buckets: 0-20, 21-40, 41-60, 61-80, 81-100
    const buckets = [
      { range: '0-20%', min: 0, max: 20, count: 0 },
      { range: '21-40%', min: 21, max: 40, count: 0 },
      { range: '41-60%', min: 41, max: 60, count: 0 },
      { range: '61-80%', min: 61, max: 80, count: 0 },
      { range: '81-100%', min: 81, max: 100, count: 0 },
    ];
    results.forEach(r => {
      const pct = r.totalQuestions > 0 ? (r.score / r.totalQuestions) * 100 : 0;
      for (const b of buckets) {
        if (pct <= b.max) { b.count++; break; }
      }
    });
    const scoreDistribution = buckets.map(b => ({ range: b.range, count: b.count }));

    res.status(200).json({
      totalQuizzes,
      avgScore: parseFloat(avgScore),
      bestScore: parseFloat(bestScore),
      totalCorrect,
      totalWrong,
      bestTopic,
      topicStats,
      recentTrend,
      scoreDistribution,
    });
  } catch (err) {
    console.error('Dashboard stats error:', err);
    res.status(500).json({ error: 'Failed to fetch dashboard stats' });
  }
});

module.exports = router;
