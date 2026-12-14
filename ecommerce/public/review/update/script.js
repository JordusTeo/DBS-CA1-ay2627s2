// --- Review functionality

document.addEventListener("DOMContentLoaded", () => {
    // ---- Authentication part, get the logged in user
    const token = localStorage.getItem("token");
    if (!token) {
        window.location.href = "/auth/login";
        return;
    }
    const username = localStorage.getItem("username") || "User";
    document.getElementById("navUsername").textContent = username;


    // Pre-fill from the review picked on "My Reviews"
    const selected = JSON.parse(localStorage.getItem("selectedReview") || "null");
    if (selected) {
        document.getElementById("reviewId").value = selected.reviewId ?? "";
        document.getElementById("rating").value = selected.rating ?? "";
        document.getElementById("reviewText").value = selected.reviewText ?? "";
    }

    document.getElementById("updateForm").addEventListener("submit", async (e) => {
        e.preventDefault();
        const btn = document.getElementById("submitBtn");
        btn.disabled = true;
        try {
            //retrieves data from the backend
            const data = await api("/api/review/update", "PUT", {
                //retrieves the reviewId, rating and reviewtext from backend to display as HTML
                reviewId: document.getElementById("reviewId").value,
                rating: document.getElementById("rating").value,
                reviewText: document.getElementById("reviewText").value,
            });
            if (data.success) {
                showToast(data.message, "success");
                localStorage.removeItem("selectedReview");
                setTimeout(() => (window.location.href = "/review/retrieve/all"), 1200);
                return;
            }
            showToast(data.message, "error");
        } catch (err) {
            showToast("Cannot connect to server.", "error");
        }
        btn.disabled = false;
    });
});