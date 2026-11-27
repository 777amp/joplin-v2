
// source-map-support adds 1-3 seconds to application startup time.
// Skip it in packaged production builds unless explicitly requested.
const isPackagedProd = !process.defaultApp && process.env.NODE_ENV !== 'development';
const enableSourceMaps = process.env.JOPLIN_ENABLE_SOURCE_MAPS === '1';

if (!process.env.JOPLIN_SOURCE_MAP_DISABLED && (!isPackagedProd || enableSourceMaps)) {
	require('source-map-support').install();
}
