const express = require('express');
const bcrypt = require('bcryptjs');
const User = require('../models/User');
const validateSignup = require('../middleware/validateSignup');
const jwt = require('jsonwebtoken');
const router = express.Router();
const auth = require('../middleware/auth'); // import auth middleware
const multer = require('multer');
const path = require('path');
const fs = require('fs')
const crypto = require('crypto');
const { pool } = require('../config/db');

const passwordResetMessage = 'If an account uses that email, a reset code has been sent.';

router.post('/forgot-password', async (req, res) => {
  const email = String(req.body.email || '').trim().toLowerCase();
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    return res.status(400).json({ message: 'Enter a valid email address.' });
  }

  try {
    const user = await User.findOne({ email });
    if (!user) {
      return res.status(404).json({
        code: 'ACCOUNT_NOT_FOUND',
        message: 'No account found for this email. Create an account first.',
      });
    }

    const { rows: recentCodes } = await pool.query(
      "SELECT created_at FROM password_reset_codes WHERE email = $1 AND created_at > NOW() - INTERVAL '1 minute'",
      [email],
    );
    if (recentCodes.length) return res.json({ message: passwordResetMessage });

    const code = crypto.randomInt(100000, 1000000).toString();
    const codeHash = crypto.createHash('sha256').update(code).digest('hex');
    await pool.query(
      `INSERT INTO password_reset_codes (email, code_hash, expires_at, attempts, created_at)
       VALUES ($1, $2, NOW() + INTERVAL '15 minutes', 0, NOW())
       ON CONFLICT (email) DO UPDATE SET code_hash = EXCLUDED.code_hash,
         expires_at = EXCLUDED.expires_at, attempts = 0, created_at = NOW()`,
      [email, codeHash],
    );

    const mailHost = process.env.MAIL_HOST;
    const mailPort = Number(process.env.MAIL_PORT || 465);
    const mailUser = process.env.MAIL_USERNAME;
    const mailPassword = process.env.MAIL_PASSWORD;
    const fromAddress = process.env.MAIL_FROM_ADDRESS || mailUser;
    if (!mailHost || !mailUser || !mailPassword || !fromAddress) {
      throw new Error('Password reset email is not configured.');
    }

    const nodemailer = require('nodemailer');
    const transporter = nodemailer.createTransport({
      host: mailHost,
      port: mailPort,
      secure: (process.env.MAIL_ENCRYPTION || '').toLowerCase() === 'ssl' || mailPort === 465,
      auth: { user: mailUser, pass: mailPassword.replace(/\s+/g, '') },
    });
    await transporter.sendMail({
      from: { name: process.env.MAIL_FROM_NAME || 'ExamPrep', address: fromAddress },
      to: email,
      subject: 'Your ExamPrep password reset code',
      text: `Your password reset code is ${code}. It expires in 15 minutes. If you did not request this, you can ignore this email.`,
      html: `<p>Your ExamPrep password reset code is:</p><p style="font-size:24px;font-weight:bold;letter-spacing:5px">${code}</p><p>This code expires in 15 minutes. If you did not request this, you can ignore this email.</p>`,
    });
    return res.json({ message: passwordResetMessage });
  } catch (error) {
    console.error('Password reset email could not be sent:', error.message);
    await pool.query('DELETE FROM password_reset_codes WHERE email = $1', [email]).catch(() => {});
    return res.status(503).json({
      message: 'Could not send the reset email. Check the server mail settings.',
    });
  }
});

router.post('/reset-password', async (req, res) => {
  const email = String(req.body.email || '').trim().toLowerCase();
  const code = String(req.body.code || '').trim();
  const password = String(req.body.password || '');
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) || !/^\d{6}$/.test(code) || password.length < 6) {
    return res.status(400).json({ message: 'Enter a valid email, six-digit code, and password of at least 6 characters.' });
  }

  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const { rows } = await client.query(
      'SELECT code_hash, expires_at, attempts FROM password_reset_codes WHERE email = $1 FOR UPDATE',
      [email],
    );
    const reset = rows[0];
    if (!reset || new Date(reset.expires_at) <= new Date() || reset.attempts >= 5) {
      await client.query('DELETE FROM password_reset_codes WHERE email = $1', [email]);
      await client.query('COMMIT');
      return res.status(400).json({ message: 'Invalid or expired reset code.' });
    }

    const suppliedHash = crypto.createHash('sha256').update(code).digest();
    const storedHash = Buffer.from(reset.code_hash, 'hex');
    if (suppliedHash.length !== storedHash.length || !crypto.timingSafeEqual(suppliedHash, storedHash)) {
      await client.query('UPDATE password_reset_codes SET attempts = attempts + 1 WHERE email = $1', [email]);
      await client.query('COMMIT');
      return res.status(400).json({ message: 'Invalid or expired reset code.' });
    }

    const hashedPassword = await bcrypt.hash(password, 10);
    await client.query('UPDATE users SET password = $1, updated_at = NOW() WHERE email = $2', [hashedPassword, email]);
    await client.query('DELETE FROM password_reset_codes WHERE email = $1', [email]);
    await client.query('COMMIT');
    return res.json({ message: 'Password reset successfully. You can now sign in.' });
  } catch (error) {
    await client.query('ROLLBACK').catch(() => {});
    console.error('Password reset failed:', error.message);
    return res.status(500).json({ message: 'Could not reset the password. Please try again.' });
  } finally {
    client.release();
  }
});

// Signup Route
router.post('/signup', validateSignup, async (req, res) => {
  try {
    const { name, email, password } = req.body;

    // Check if user already exists
    const existingUser = await User.findOne({ email: email.toLowerCase() });
    if (existingUser) {
      return res.status(409).json({ message: "Email already in use" });
    }

    // Hash password
    const hashedPassword = await bcrypt.hash(password, 10);

    // Create user
    const user = await User.create({
      name,
      email,
      password: hashedPassword
    });
    res.status(201).json({ message: "User registered successfully", tokenBalance: user.tokenBalance });

  } catch (error) {
    console.error("Signup error:", error);
    res.status(500).json({ message: "Server error" });
  }
});
router.post('/login', async (req, res) => {
  const { email, password } = req.body;

  try {
    const user = await User.findOne({ email: email.toLowerCase() });
    if (!user)
      return res.status(400).json({ message: 'Invalid email or password' });

const isMatch = await bcrypt.compare(password, user.password);
    if (!isMatch)
      return res.status(400).json({ message: 'Invalid email or password' });

    let accountRestored = false;
    if (user.deletionRequestedAt) {
      const deletionDate = new Date(user.deletionRequestedAt);
      if (deletionDate.getTime() <= Date.now() - 14 * 24 * 60 * 60 * 1000) {
        return res.status(410).json({ message: 'The 14-day recovery period has passed and this account is no longer available.' });
      }
      const restored = await pool.query(
        `UPDATE users SET deletion_requested_at = NULL
         WHERE id = $1 AND deletion_requested_at > NOW() - INTERVAL '14 days'
         RETURNING id`,
        [user._id],
      );
      if (!restored.rows.length) {
        return res.status(410).json({ message: 'The 14-day recovery period has passed and this account is no longer available.' });
      }
      accountRestored = true;
    }

    user.tokenBalance = await User.refreshDailyTokens(user._id);

    const token = jwt.sign({ id: user._id }, 'your_jwt_secret', { expiresIn: '7d' });

    res.json({
      message: 'Login successful',
      token,
      user: {
        _id: user._id,
        name: user.name,
        email: user.email,
        isPremium: user.isPremium,
        tokenBalance: user.tokenBalance,
      },
      accountRestored,
    });
  } catch (err) {
    console.error(err);
    res.status(500).json({ message: 'Server error' });
  }
});

router.post('/delete-account', auth, async (req, res) => {
  try {
    const { rows } = await pool.query(
      `UPDATE users SET deletion_requested_at = NOW()
       WHERE id = $1 AND deletion_requested_at IS NULL
       RETURNING deletion_requested_at + INTERVAL '14 days' AS deletion_date`,
      [req.user.id],
    );
    if (!rows.length) return res.status(404).json({ message: 'Account not found or deletion is already scheduled.' });
    return res.json({
      message: 'Account deletion is scheduled. Sign in again within 14 days to cancel and recover your account.',
      deletionDate: rows[0].deletion_date,
    });
  } catch (error) {
    console.error('Account deletion request failed:', error.message);
    return res.status(500).json({ message: 'Could not schedule account deletion. Please try again.' });
  }
});

const storage = multer.diskStorage({
  destination: function (req, file, cb) {
    const uploadPath = path.join(__dirname, '../uploads');
    if (!fs.existsSync(uploadPath)) {
      fs.mkdirSync(uploadPath, { recursive: true });
    }
    cb(null, uploadPath);
  },
  filename: function (req, file, cb) {
    const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1e9);
    const ext = path.extname(file.originalname);
    cb(null, req.user.id + '-' + uniqueSuffix + ext);
  }
});

const fileFilter = (req, file, cb) => {
  if (file.mimetype.startsWith('image/')) {
    cb(null, true);
  } else {
    cb(new Error('Only images are allowed!'), false);
  }
};

const upload = multer({ 
  storage: storage,
  fileFilter: fileFilter,
  limits: { fileSize: 5 * 1024 * 1024 } // 5MB limit
});

// GET Profile
router.get('/profile', auth, async (req, res) => {
  try {
    await User.refreshDailyTokens(req.user.id);
    const user = await User.findById(req.user.id);
    if (!user) return res.status(404).json({ message: 'User not found' });

    delete user.password;

    // Convert image path to URL
    if (user.image) {
      user.image = `${req.protocol}://${req.get('host')}/uploads/${user.image.replace(/\\/g, '/')}`;
    }

    res.json(user);
  } catch (err) {
    console.error("Profile fetch error:", err);
    res.status(500).json({ message: 'Server error' });
  }
});

// PUT Profile (with Multer middleware)
router.put('/profile', auth, upload.single('image'), async (req, res) => {
  try {
    const updates = {
      name: req.body.name,
      phone: req.body.phone,
      location: req.body.location,
    };

    if (req.body.password) {
      const salt = await bcrypt.genSalt(10);
      updates.password = await bcrypt.hash(req.body.password, salt);
    }

    // Save only filename to DB
    if (req.file) {
      updates.image = req.file.filename;
    }

    const user = await User.updateById(req.user.id, updates);
    if (!user) return res.status(404).json({ message: 'User not found' });
    delete user.password;

    // Convert filename to public URL
    if (user.image) {
      user.image = `${req.protocol}://${req.get('host')}/uploads/${user.image}`;
    }

    res.json(user);
  } catch (err) {
    console.error("Update profile error:", err);
    res.status(500).json({ message: 'Server error' });
  }
});
module.exports = router;


