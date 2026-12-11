const reviewModel = require("../models/reviewModel");

// Treats "", undefined, null input as NULL and database function does the validation instead

const val = (v) => (v === undefined || v === null || v === "" ? null : v);

const createReview = async (req, res) => {
    try {
        const { productId, rating, reviewText } = req.body;
        const id = await reviewModel.createReview(req.user.id, val(productId), val(rating), val(reviewText));
        res.status(201).json({ success: true, message: "Review created successfully.", reviewId: id });
    } catch (err) {
        console.error("Error createReview:", err);
        res.status(500).json(err);
    }
};

const getMyReviews = async (req, res) => {
    try {
        const reviews = await reviewModel.getReviews(req.user.id);
        res.json({ success: true, reviews });
    } catch (err) {
        console.error("Error getMyReviews:", err);
        res.status(500).json(err);
    }
};

const updateReview = async (req, res) => {
    try {
        const { reviewId, rating, reviewText } = req.body;
        await reviewModel.updateReview(req.user.id, val(reviewId), val(rating), val(reviewText));
        res.json({ success: true, message: "Review updated successfully." });
    } catch (err) {
        console.error("Error updateReview:", err);
        res.status(500).json(err);
    }
};

const deleteReview = async (req, res) => {
    try {
        const { reviewId } = req.body;
        const deletedComments = await reviewModel.deleteReview(req.user.id, val(reviewId));
        res.json({
            success: true,
            message: `Review deleted successfully (${deletedComments} related comment${deletedComments === 1 ? "" : "s"} removed).`,
        });
    } catch (err) {
        console.error("Error deleteReview:", err);
        res.status(500).json(err);
    }
};

module.exports = { createReview, getMyReviews, updateReview, deleteReview };