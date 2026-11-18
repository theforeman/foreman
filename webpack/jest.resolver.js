const path = require('path');

const foremanNodeModules = path.resolve(__dirname, '..', 'node_modules');

// Plugins list foreman/node_modules as an absolute moduleDirectories entry.
// Jest searches absolute entries before nested node_modules, so a package inside
// foreman/node_modules would get the hoisted copy of its dependency instead of
// its own nested one (e.g. @testing-library/dom needs pretty-format@27, but
// jest hoists pretty-format@26). Requests coming from foreman/node_modules use
// plain Node resolution instead.
module.exports = (request, options) => {
  if (
    options.basedir &&
    options.basedir.startsWith(`${foremanNodeModules}${path.sep}`)
  ) {
    return options.defaultResolver(request, {
      ...options,
      moduleDirectory: ['node_modules'],
    });
  }
  return options.defaultResolver(request, options);
};
