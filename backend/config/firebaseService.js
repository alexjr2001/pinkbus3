const admin = require("firebase-admin");
const serviceAccount = require("../firebase_key.json");

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  databaseURL: "https://pinkbus-d049e-default-rtdb.firebaseio.com" // Replace with your Firebase URL
});

const db = admin.database();
module.exports = db;
