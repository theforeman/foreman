import 'core-js/shim';
import 'regenerator-runtime/runtime';
import Cookies from 'js-cookie';
import jstz from 'jstz';
import ipaddr from 'ipaddr.js';
import diff from 'diff';
import { installReactDefaultPropsConsoleFilter } from './react_app/common/reactDefaultPropsConsoleFilter';

import compute from './foreman_compute_resource';
import componentRegistry from './react_app/components/componentRegistry';
import i18n from './react_app/common/I18n';
import * as document from './react_app/common/document';
import hosts from './foreman_hosts';
import * as store from './foreman_store';
import * as authSource from './foreman_auth_source';
import * as tools from './foreman_tools';
import * as users from './foreman_users';
import * as sshKeys from './foreman_ssh_keys';
import * as httpProxies from './foreman_http_proxies';
import * as toastNotifications from './foreman_toast_notifications';
import * as editor from './foreman_editor';
import * as nav from './foreman_navigation';
import * as medium from './foreman_medium';
import * as templateInputs from './foreman_template_inputs';
import * as templateKind from './foreman_template_kind';
import * as advancedFields from './foreman_advanced_fields';
import * as configReportsModalDiff from './foreman_config_reports_modal_diff';
import * as dashboard from './dashboard';
import * as spice from './spice';
import * as lookupKeys from './foreman_lookup_keys';
import './react_app/common/MountingService';
import './foreman_overrides';
import './bundle_novnc';

installReactDefaultPropsConsoleFilter();

// Set the public path for dynamic imports
/* eslint-disable-next-line */
__webpack_public_path__ = `${window.URL_PREFIX || ''}/webpack/`;

const wrapPluginExports = () => {
  const exported = window.TheForeman && window.TheForeman.reactExports;
  if (!exported) return;
  const reported = new Set();
  window.TheForeman.reactExports = new Proxy(exported, {
    get(target, property, receiver) {
      if (
        typeof property === 'string' &&
        property !== 'then' &&
        !(property in target) &&
        !reported.has(property)
      ) {
        reported.add(property);
        // eslint-disable-next-line no-console
        console.warn(
          `foremanReact export "${property}" is not part of the plugin API`
        );
      }
      return Reflect.get(target, property, receiver);
    },
  });
};

wrapPluginExports();

window.tfm = Object.assign(window.tfm || {}, {
  authSource,
  tools,
  users,
  computeResource: compute,
  sshKeys,
  hosts,
  httpProxies,
  toastNotifications,
  editor,
  nav,
  medium,
  templateInputs,
  templateKind,
  advancedFields,
  configReportsModalDiff,
  dashboard,
  i18n,
  spice,
  document,
  componentRegistry,
  store,
  lookupKeys,
  Cookies,
});

window.jstz = jstz;
window.ipaddr = ipaddr;
window.diff = diff;
