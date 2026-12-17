import mock from './mockData.json';

// liveData.json is generated from Salesforce CSV exports (scripts/csv-to-mockdata.mjs) and is gitignored.
const live = import.meta.glob('./liveData.json', { eager: true, import: 'default' });
export const isLive = './liveData.json' in live;
export default isLive ? live['./liveData.json'] : mock;
