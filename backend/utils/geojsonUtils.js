const fs = require("fs");
const path = require("path");

/**
 * Carga una ruta desde un archivo GeoJSON local.
 * @param {string} routeName - Nombre del archivo de la ruta (sin extensión).
 * @returns {Array} Lista de coordenadas [{ latitude, longitude }]
 */
function getRouteFromFile(routeName) {
    const filePath = path.join(__dirname, "../data/routes", `${routeName}.geojson`);

    // Verifica si el archivo existe
    if (!fs.existsSync(filePath)) {
        console.error(`🚫 Archivo no encontrado: ${filePath}`);
        return [];
    }
    console.log(`Si se encontrooooo: ${filePath}`);

    try {
        // Leer el archivo y convertirlo a JSON
        const geojsonData = JSON.parse(fs.readFileSync(filePath, "utf8"));

        // Extraer coordenadas (suponiendo que es LineString)
        const coordinates = geojsonData.features.find(f => f.geometry.type === "LineString")?.geometry.coordinates || [];

        // Convertir a formato [{ latitude, longitude }]
        return coordinates.map(coord => ({
            latitude: coord[1],
            longitude: coord[0]
        }));
    } catch (error) {
        console.error("❌ Error al leer el archivo GeoJSON:", error);
        return [];
    }
}

module.exports = { getRouteFromFile };
