const { query } = require("../config/database");

const createComment = async (memberId, reviewId, commentText, parentCommentId) => {
    const result = await query(
        "SELECT public.create_comment($1, $2, $3, $4) AS id",
        [memberId, reviewId, commentText, parentCommentId]
    );
    return result.rows[0].id;
};

const getComments = async (reviewId, productId) => {
    const result = await query(
        "SELECT * FROM public.get_comments($1, $2)",
        [reviewId, productId]
    );
    return result.rows;
};

const deleteComment = async (memberId, commentId) => {
    const result = await query(
        "SELECT public.delete_comment($1, $2) AS removed",
        [memberId, commentId]
    );
    return result.rows[0].removed;
};

module.exports = { createComment, getComments, deleteComment };