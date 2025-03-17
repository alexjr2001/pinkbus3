const db = require("../config/firebaseService");
const geolib = require("geolib");
const { getRouteFromFile } = require("../utils/geojsonUtils");

const TOLERANCE_METERS = 50;
const ONE_MINUTE_MILISECONDS = 60000;

/**
 * Verifica si un usuario está dentro de la ruta
 * @param {Object} userLocation - { latitude, longitude }
 * @param {Array} route - Lista de puntos de la ruta
 * @returns {boolean} true si está dentro, false si está fuera
 */
function isUserOnRoute(userLocation, route) {
    return route.some(point =>
        geolib.getDistance(
            { latitude: userLocation.latitude, longitude: userLocation.longitude },
            { latitude: point.latitude, longitude: point.longitude }
        ) <= TOLERANCE_METERS
    );
}

function isNotUpdatingLocation(userData){
    let currentTime = Date.now();
    if((currentTime - userData.lastUpdated)>ONE_MINUTE_MILISECONDS){
        return true;
    }
    return false;
}

/**
 * Verifica cada minuto si los usuarios están dentro de la ruta y actualiza Firebase
 */
async function verifyUserLocations() {
    const combisSnapshot = await db.ref("combis").once("value");

    for (const combiSnapshot of combisSnapshot.val() ? Object.entries(combisSnapshot.val()) : []) {
        const combiId = combiSnapshot[0];  // Nombre de la combi (Ej: "CAYMA")
        const combiData = combiSnapshot[1];

        console.log(`🚐 Procesando combi: ${combiId}`);

        if (!combiData.locations) {
            console.log(`⚠ No hay ubicaciones en ${combiId}, saltando...`);
            continue;
        }

        // 🔥 Cargar la ruta desde el archivo local
        const route = getRouteFromFile(combiId);
        if (route.length === 0) {
            console.log(`🚫 No se encontró la ruta para ${combiId}, saltando...`);
            continue;
        }

        console.log(`✅ Ruta cargada para ${combiId}, verificando usuarios...`);

        // 🔍 Recorrer cada usuario dentro de locations
        for (const [userId, userData] of Object.entries(combiData.locations)) {
            if (userData.isCombiActive) {
                const userLocation = { latitude: userData.latitude, longitude: userData.longitude };
                console.log(`👤 Verificando usuario ${userId} en ${combiId}`);

                if (!isUserOnRoute(userLocation, route)) {
                    console.log(`⚠ Usuario ${userId} está fuera de la ruta en ${combiId}. Desactivando...`);
                    await db.ref(`combis/${combiId}/locations/${userId}`).update({ isCombiActive: false });
                }
                else if(userData.lastUpdated && isNotUpdatingLocation(userData)){
                    console.log(`⚠ Usuario ${userId} no ha actualizado hace un minuto en ${combiId}. Desactivando...`);
                    await db.ref(`combis/${combiId}/locations/${userId}`).update({ isCombiActive: false });
                }
                else{
                    console.log("SI ESTÁ DENTRO PAAAA");
                }
            }
        }
    }
}

// 🔄 Ejecutar cada minuto
setInterval(verifyUserLocations, 60 * 1000);

console.log("✅ Verificación de ubicaciones activada cada minuto.");
