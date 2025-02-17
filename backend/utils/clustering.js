const geolib = require("geolib");

function clusterUsers(users) {
    let clusters = [];
    let used = new Set();
    let clusterId = 1;

    users.forEach((user, index) => {
        if (used.has(user.id)) return;
        let cluster = {
            id_cluster: `cluster_${clusterId++}`,
            users: {[user.id]: true},
            lat: user.lat,
            lng: user.lng
        };
        //console.log(cluster);

        for (let i = index + 1; i < users.length; i++) {
            if (!used.has(users[i].id)) {
                let distance = geolib.getDistance(
                    { latitude: user.lat, longitude: user.lng },
                    { latitude: users[i].lat, longitude: users[i].lng }
                );

                if (distance < 100) {
                    cluster.users[users[i].id]=true;
                    cluster.lat = (cluster.lat + users[i].lat) / 2;
                    cluster.lng = (cluster.lng + users[i].lng) / 2;
                    used.add(users[i].id);
                }
            }
        }
        // Only add clusters that have at least one user
        if (Object.keys(cluster.users).length > 0) {
            clusters.push(cluster);
        }
        //console.log(clusters);

        used.add(user.id);
    });

    return clusters;
}

module.exports = clusterUsers
