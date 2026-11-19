/* eslint-disable spellcheck/spell-checker */
const fs = require('fs');
const path = require('path');

const nodeModules = path.resolve(__dirname, '..', 'node_modules');
const packageJsonPath = path.resolve(__dirname, '..', 'package.json');
const packageJson = JSON.parse(fs.readFileSync(packageJsonPath, 'utf8'));

const dependencies = {
  ...packageJson.dependencies,
  ...packageJson.devDependencies,
  '@apollo/client/testing': '@apollo/client/testing',
}; // Use shared dependencies from foreman node_modules and not plugin node_modules to avoid jest errors due to multiple instances of same package

const moduleNameMapper = {};
const moduleMapperExclusions = new Set([
  // Jest 26 pins pretty-format@26 (default export). @testing-library/dom@9 needs
  // pretty-format@27+ (prettyFormat.format). Forcing the root copy breaks RTL errors.
  'pretty-format',
]);
Object.keys(dependencies).forEach(dep => {
  if (moduleMapperExclusions.has(dep)) {
    return;
  }
  moduleNameMapper[`^${dep}$`] = path.resolve(nodeModules, dep);
});

const foremanReactFull = path.resolve(
  __dirname,
  'assets/javascripts/react_app'
);
const foremanTest = path.resolve(__dirname, 'theforeman_test_dependencies.js');

module.exports = {
  resolver: path.resolve(__dirname, 'jest.resolver.js'),
  verbose: true,
  logHeapUsage: true,
  maxWorkers: 2,
  collectCoverage: true,
  coverageReporters: ['lcov'],
  coverageDirectory: `../coverage`,
  setupFiles: [require.resolve('jest-prop-type-error')],
  testMatch: [
    '**/__tests__/**/*.test.(js|ts|tsx)',
    '**/?(*.)+(spec|test).(js|ts|tsx)',
  ],
  testPathIgnorePatterns: [
    '/gems/',
    '<rootDir>/.vendor/',
    '/node_modules/',
    '<rootDir>/foreman/',
    '.+fixtures.+',
    'foreman/webpack', // dont test foreman core in plugins
  ],
  moduleDirectories: [`node_modules`, '<rootDir>/node_modules'],
  transform: {
    '^.+\\.js?$': 'babel-jest',
    '\\.(gql|graphql)$': require.resolve('jest-transform-graphql'), // for graphql-tag
  },
  moduleNameMapper: {
    '^.+\\.(png|gif|css|scss)$': `${nodeModules}/identity-obj-proxy/src/index.js`,
    ...moduleNameMapper,
    '^@patternfly/react-table/deprecated$': `${nodeModules}/@patternfly/react-table/deprecated`,
    '^@patternfly/react-core/deprecated$': `${nodeModules}/@patternfly/react-core/deprecated`,
    '^@patternfly/react-charts/victory$': `${nodeModules}/@patternfly/react-charts/victory`,
    '^dnd-core$': `${nodeModules}/dnd-core/dist/cjs`,
    '^react-dnd$': `${nodeModules}/react-dnd/dist/cjs`,
    '^react-dnd-html5-backend$': `${nodeModules}/react-dnd-html5-backend/dist/cjs`,
    '^react-dnd-touch-backend$': `${nodeModules}/react-dnd-touch-backend/dist/cjs`,
    '^react-dnd-test-backend$': `${nodeModules}/react-dnd-test-backend/dist/cjs`,
    '^react-dnd-test-utils$': `${nodeModules}/react-dnd-test-utils/dist/cjs`,
    '^foremanReact(.*)$': `${foremanReactFull}/$1`,
    '^foremanJSTestSetup$': path.resolve(__dirname, 'core_test_setup.js'),
    '^@theforeman/test$': foremanTest,
    '^react-redux-test-utils$': foremanTest,
    '^victory(.*)$': `${nodeModules}/victory$1`,
  },
  globals: {
    __testing__: true,
    URL_PREFIX: '',
  },
};
