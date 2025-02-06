const express = require("express");
const router = express.Router();
const { generateClusters } = require("../controllers/clusteringController");

router.get("/generate-clusters", generateClusters);

module.exports = router;
