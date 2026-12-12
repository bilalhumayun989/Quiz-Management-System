const jwt = require('jsonwebtoken');
const { pool } = require('../config/db');

const auth = async (req, res, next) => {
  const authHeader = req.headers.authorization;

  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return res.status(401).json({ message: 'Authorization denied' });
  }

  const token = authHeader.split(' ')[1];

  try {
    const decoded = jwt.verify(token, 'your_jwt_secret');
    const { rows } = await pool.query('SELECT deletion_requested_at FROM users WHERE id = $1', [decoded.id]);
    if (!rows.length) return res.status(401).json({ message: 'Account not found.' });
    if (rows[0].deletion_requested_at) {
      return res.status(410).json({ message: 'This account is scheduled for deletion. Sign in again within 14 days to restore it.' });
    }
    req.user = decoded; // decoded contains the `id`
    next();
  } catch (err) {
    if (['JsonWebTokenError', 'TokenExpiredError', 'NotBeforeError'].includes(err.name)) {
      return res.status(401).json({ message: 'Invalid token' });
    }
    if (err.code) return res.status(503).json({ message: 'Could not verify your account. Please try again.' });
    res.status(401).json({ message: 'Invalid token' });
  }
};

module.exports = auth;
