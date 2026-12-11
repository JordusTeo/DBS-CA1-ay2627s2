const express = require('express');
const router = express.Router();
const commentController = require('../controllers/commentController.js');
const { verifyToken } = require('../middleware/auth');

router.post("/create", verifyToken, commentController.createComment);
router.get("/retrieve/:reviewId", verifyToken, commentController.getComments);
router.delete("/delete", verifyToken, commentController.deleteComment);

// Updating of comments is not required

module.exports = router;