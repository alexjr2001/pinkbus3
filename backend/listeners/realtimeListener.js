const db = require("../config/firebaseService");
const clusterUsers = require("../utils/clustering");

let clusterUpdateTimers = {};

function updateClusters(combiId) {
    clearTimeout(clusterUpdateTimers[combiId]);
    clusterUpdateTimers[combiId]=setTimeout(()=>{

        db.ref(`combis/${combiId}`).once("value", snapshot => {
            if (snapshot.exists()) {
                const combiData = snapshot.val();
                
                if (!combiData.locations) {
                    console.log(`🚫 No users in combi ${combiId}, deleting clusters.`);
                    db.ref(`combis/${combiId}/clusters`).remove();
                    return;
                }
                
                let users = [];
                let hasActiveUsers = false; // 🔥 Track if there's at least one active user
                
                snapshot.child("locations").forEach(child => {
                    let data = child.val();
                    if (data.isCombiActive === true) {
                        hasActiveUsers = true; // 🔥 At least one user is active
                        users.push({ id: child.key, lat: data.latitude, lng: data.longitude });
                    }
                });
                
                if (!hasActiveUsers) {
                    console.log(`❌ No active users in combi ${combiId}, deleting clusters.`);
                    db.ref(`combis/${combiId}/clusters`).remove();
                    return;
                }
                
                const clusters = clusterUsers(users);
                
                // If clusters exist, save them; otherwise, delete existing clusters
                if (clusters.length > 0) {
                    db.ref(`combis/${combiId}/clusters`).set(clusters);
                    console.log(`✔ Clusters updated for combi ${combiId}`);
                } else {
                    console.log(`🗑 No clusters left in combi ${combiId}, deleting.`);
                    db.ref(`combis/${combiId}/clusters`).remove();
                }
            }
        });
        delete clusterUpdateTimers[combiId];
    },100);
}


// Listen for location changes in active combis only
db.ref("combis").on("child_changed", snapshot => {
    const combiId = snapshot.key;
    if (snapshot.child("locations").exists() || snapshot.child("isCombiActive").exists()) {
        console.log(`🔄 Change detected in ${combiId}, checking if active...`);
        updateClusters(combiId);
    }
});

console.log("🔵 Listening for Firebase location updates...");
