const express = require('express');
const dotenv = require('dotenv');
dotenv.config();

const { connectDB } = require('./config/db');
const { deleteExpiredAccounts } = require('./services/accountDeletion');
const authRoutes = require('./routes/authRoutes');
const cors = require('cors');
const topicRoute = require('./routes/topicRoute')
const questionRoute = require('./routes/questionRoute');
const path = require('path');
const app = express();
app.use('/uploads', express.static(path.join(__dirname, 'uploads')));
app.use(cors());
app.use(express.json());
app.use('/api/auth', authRoutes);
app.use('/api/topic', topicRoute);
app.get('/', (req, res) => {
    res.send('Backend Working');
});
app.use('/api/questions', questionRoute);
app.use('/api/result', require('./routes/quizResult'));
app.use('/api/ads', require('./routes/adRewards'));
app.use('/api/premium', require('./routes/premiumRoutes'));
const PORT = process.env.PORT || 5005;

connectDB()
  .then(() => {
    deleteExpiredAccounts().catch((error) => console.error('Expired-account cleanup failed:', error.message));
    const cleanupTimer = setInterval(() => {
      deleteExpiredAccounts().catch((error) => console.error('Expired-account cleanup failed:', error.message));
    }, 6 * 60 * 60 * 1000);
    cleanupTimer.unref();
    app.listen(PORT, '0.0.0.0', () => {
      console.log(`Server running on http://0.0.0.0:${PORT}`);
    });
  })
  .catch((error) => {
    console.error('Could not start the server:', error.message);
    process.exit(1);
  });
