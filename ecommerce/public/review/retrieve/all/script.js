// --- Review functionality

// Reviews are displayed as an array, while initially having 0 items
// Each index is 1 review
let myReviews = [];

document.addEventListener("DOMContentLoaded", async () => {
    // ---- Authentication part, get the logged in user
    const token = localStorage.getItem("token");
    if (!token) {
        window.location.href = "/auth/login";
        return;
    }
    // Gets the current username of the logged in user and displays it in the navbar
    const username = localStorage.getItem("username") || "User";
    document.getElementById("navUsername").textContent = username;


    try {
        //retrieves data from the backend
        const data = await api("/api/review/retrieve/all");
        if (!data.success) {
            document.getElementById("reviewList").innerHTML = `<p class="empty">${escapeHtml(data.message)}</p>`;
            return;
        }

        /* The array will be filled with the reviews and execute the function to list
        the reviews in the HTML */
        myReviews = data.reviews;
        render();
    } catch (err) {
        showToast("Cannot connect to server.", "error");
    }

});

// The list of reviews that will be displayed 

function render() {
    // Get the id of the section where the reviews will be displayed in the HTML
    const list = document.getElementById("reviewList");
    if (myReviews.length === 0) {
        list.innerHTML = '<p class="empty">You have not written any reviews yet.</p>';
        return;
    }

    // lists the reviews in the format below
    list.innerHTML = myReviews.map((r) => `
    <div class="review-item">
      <h3>Review ID: ${r.reviewId}</h3>
      <p>Product Name: ${escapeHtml(r.productName)}</p>
      <p>Rating: ${starsHtml(r.rating)}</p>
      <p>Review Text: ${escapeHtml(r.reviewText)}</p>
      <p>Last Updated: ${formatDate(r.updatedAt)}</p>
      <div class="review-actions">
        <button class="btn btn-secondary btn-small" onclick="goUpdate(${r.reviewId})">Update</button>
        <button class="btn btn-secondary btn-small" onclick="goDelete(${r.reviewId})">Delete</button>
      </div>
    </div>`).join("");
}

// The update and delete reviews that will warp the user to the update and delete page respectively
function goUpdate(reviewId) {
    const r = myReviews.find((x) => x.reviewId === reviewId);
    localStorage.setItem("selectedReview", JSON.stringify({ reviewId: r.reviewId, rating: r.rating, reviewText: r.reviewText }));
    window.location.href = "/review/update";
}

function goDelete(reviewId) {
    localStorage.setItem("selectedReview", JSON.stringify({ reviewId }));
    window.location.href = "/review/delete";
}
