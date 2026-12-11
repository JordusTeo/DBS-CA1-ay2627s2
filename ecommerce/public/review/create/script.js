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

  // --- review logic
  const productId = localStorage.getItem("selectedProductId");
  const productName = localStorage.getItem("selectedProductName");
  if (productId) document.getElementById("productId").value = productId;
  if (productName) document.getElementById("pageTitle").textContent = `Create Review for ${productName}`;


  let toastTimer;
  function showToast(message, type = "success") {
    let el = document.getElementById("toast");
    if (!el) {
      el = document.createElement("div");
      el.id = "toast";
      document.body.appendChild(el);
    }
    el.textContent = message;
    el.className = `toast ${type}`;
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => el.classList.add("hidden"), 5000);
  }



  document.getElementById("createForm").addEventListener("submit", async (e) => {
    e.preventDefault();
    const btn = document.getElementById("submitBtn");
    btn.disabled = true;
    try {
      const data = await api("/api/review/create", "POST", {
        productId: document.getElementById("productId").value,
        rating: document.getElementById("rating").value,
        reviewText: document.getElementById("reviewText").value,
      });
      if (data.success) {
        showToast(data.message, "success");
        localStorage.removeItem("selectedProductId");
        localStorage.removeItem("selectedProductName");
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