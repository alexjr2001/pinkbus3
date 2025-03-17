const db = require("../config/firebaseService");
const clusterUsers = require("../utils/clustering");

async function generateClusters(req, res) {
    /*
    Generates the clusters for the first time after initializing the application.
    */
    try {
        const snapshot = await db.ref("combis").once("value");
        const combis = snapshot.val();

        if (!combis) return res.json({ success: false, message: "No registered combis" });

        let clusterData = {};

        Object.keys(combis).forEach(combiId => {
            const locations = combis[combiId].locations;
        
            if (!locations) {
                console.log(`🗑 No users in combi ${combiId}, deleting clusters.`);
                db.ref(`combis/${combiId}/clusters`).remove();
                return;
            }
        
            // 🔥 Check if at least one user in locations has isCombiActive = true
            const activeUsers = Object.keys(locations).filter(userId => locations[userId].isCombiActive === true);
        
            if (activeUsers.length === 0) {
                console.log(`❌ No active users in combi ${combiId}, skipping clustering.`);
                db.ref(`combis/${combiId}/clusters`).remove(); // Remove clusters if no active users
                return;
            }
        
            let users = activeUsers.map(userId => {
                let userData = locations[userId];
                return { id: userId, lat: userData.lat, lng: userData.lng };
            });
        
            clusterData[combiId] = clusterUsers(users);
        });
        

        // Save only non-empty clusters
        for (const combiId in clusterData) {
            if (clusterData[combiId].length > 0) {
                await db.ref(`combis/${combiId}/clusters`).set(clusterData[combiId]);
                console.log(`✔ Clusters saved for combi ${combiId}`);
            } else {
                console.log(`🗑 No clusters left in combi ${combiId}, deleting.`);
                await db.ref(`combis/${combiId}/clusters`).remove();
            }
        }

        res.json({ success: true, clusters: clusterData });
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
}

module.exports = { generateClusters };
