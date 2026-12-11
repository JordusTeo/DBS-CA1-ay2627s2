const commentModel = require("../models/commentModel");

// Treats "", undefined, null input as NULL and database function does the validation instead

const val = (v) => (v === undefined || v === null || v === "" ? null : v);

const createComment = async (req, res) => {
    try {
        const { reviewId, commentText, parentCommentId } = req.body;
        const id = await commentModel.createComment(
            req.user.id, val(reviewId), val(commentText), val(parentCommentId)
        );
        res.status(201).json({ success: true, message: "Comment posted.", commentId: id });
    } catch (err) {
        handleDbError(err, res);
    }
};

const getComments = async (req, res) => {
    try {
        const comments = await commentModel.getComments(req.params.reviewId, null);
        res.json({ success: true, comments });
    } catch (err) {
        handleDbError(err, res);
    }
};

const deleteComment = async (req, res) => {
    try {
        const removed = await commentModel.deleteComment(req.user.id, val(req.body.commentId));
        res.json({
            success: true,
            message: removed > 1 ? `Comment and ${removed - 1} repl${removed === 2 ? "y" : "ies"} deleted.` : "Comment deleted.",
        });
    } catch (err) {
        handleDbError(err, res);
    }
};

module.exports = { createComment, getComments, deleteComment };