const express = require("express");
const app = express();
const clusteringRoutes = require("./routes/clusteringRoutes");
require("./listeners/realtimeListener"); // Listen to Firebase changes
require("./listeners/locationVerifier");

app.use("/api", clusteringRoutes);

app.get("/", (req, res) => {
    res.send("🚀 Server listening for Firebase updates...");
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => console.log(`🌍 Server running on port ${PORT}`));
