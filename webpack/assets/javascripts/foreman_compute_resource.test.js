/* eslint-disable jquery/no-ajax */
/* eslint-disable jquery/no-serialize */
import $ from 'jquery';
import { testConnection } from './foreman_compute_resource';
import {
  authenticationTypeSelected,
  applicationCredentialIdChanged,
} from './compute_resource/openstack';

jest.unmock('jquery');
jest.unmock('./foreman_compute_resource');
jest.unmock('./compute_resource/openstack');
jest.mock('./foreman_toast_notifications', () => ({ notify: jest.fn() }));

const fields = project => `
<div id="compute_connection">
  <select name="compute_resource[authentication_type]" id="compute_resource_authentication_type">
    <option value="password">Password</option>
    <option value="application_credentials" selected>Application credentials</option>
  </select>
  <div id="openstack_password_credentials" class="hide">
    <input id="compute_resource_user" name="compute_resource[user]" disabled>
    <input id="compute_resource_password" name="compute_resource[password]" disabled type="password">
  </div>
  <div id="openstack_application_credentials">
    <input id="compute_resource_application_credential_id" name="compute_resource[application_credential_id]" value="id">
    <input id="compute_resource_application_credential_secret" name="compute_resource[application_credential_secret]" type="password">
    <input id="compute_resource_application_credential_project" name="compute_resource[application_credential_project]" readonly disabled value="${project}">
  </div>
  <button id="test_connection_button" data-url="/test_connection" type="button">Test Connection</button>
  <span id="test_connection_indicator"></span>
</div>`;

const byId = id => document.getElementById(`compute_resource_${id}`);
const formData = () => new URLSearchParams($('form').serialize());

describe('OpenStack compute resource authentication', () => {
  beforeEach(() => {
    document.body.innerHTML = `<form>${fields('old-project')}</form>`;
    global.reloadOnAjaxComplete = jest.fn();
  });

  afterEach(() => {
    jest.restoreAllMocks();
    delete global.reloadOnAjaxComplete;
  });

  it('switches the active fields and clears the previous secret and project', () => {
    byId('application_credential_secret').value = 'synthetic-secret';
    byId('authentication_type').value = 'password';
    authenticationTypeSelected(byId('authentication_type'));
    expect(byId('password').disabled).toBe(false);
    expect(byId('user').disabled).toBe(false);
    expect(byId('application_credential_secret').disabled).toBe(true);
    expect(byId('application_credential_secret').value).toBe('');
    expect(byId('application_credential_project').value).toBe('');
    byId('password').value = 'synthetic-password';
    expect(
      formData().has('compute_resource[application_credential_secret]')
    ).toBe(false);
    byId('authentication_type').value = 'application_credentials';
    authenticationTypeSelected(byId('authentication_type'));
    expect(byId('password').disabled).toBe(true);
    expect(byId('password').value).toBe('');
    expect(byId('application_credential_secret').disabled).toBe(false);
    expect(byId('application_credential_project').disabled).toBe(true);
  });

  it('clears the old secret and project on credential ID change', () => {
    byId('application_credential_secret').value = 'synthetic-secret';
    applicationCredentialIdChanged();
    expect(byId('application_credential_secret').value).toBe('');
    expect(byId('application_credential_project').value).toBe('');
  });

  it('keeps the submitted application secret in the browser after the connection test', () => {
    byId('application_credential_secret').value = 'synthetic-secret';
    const ajax = jest.spyOn($, 'ajax').mockImplementation(options => {
      options.success(`<form>${fields('keystone-project')}</form>`);
      options.complete();
    });
    testConnection(document.getElementById('test_connection_button'));
    const sent = new URLSearchParams(ajax.mock.calls[0][0].data);
    expect(sent.get('compute_resource[application_credential_secret]')).toBe(
      'synthetic-secret'
    );
    expect(sent.has('compute_resource[password]')).toBe(false);
    expect(sent.has('compute_resource[application_credential_project]')).toBe(
      false
    );
    expect(byId('application_credential_secret').value).toBe(
      'synthetic-secret'
    );
    expect(byId('application_credential_project').value).toBe(
      'keystone-project'
    );
  });

  it('does not restore a stale response or secret after a mode change', () => {
    byId('application_credential_secret').value = 'synthetic-secret';
    const ajax = jest.spyOn($, 'ajax').mockImplementation(() => {});
    testConnection(document.getElementById('test_connection_button'));
    byId('authentication_type').value = 'password';
    authenticationTypeSelected(byId('authentication_type'));
    byId('password').value = 'new-password';
    const { success, complete } = ajax.mock.calls[0][0];
    success(`<form>${fields('stale-project')}</form>`);
    complete();
    expect(byId('authentication_type').value).toBe('password');
    expect(byId('password').value).toBe('new-password');
    expect(byId('application_credential_secret').value).toBe('');
    expect(byId('application_credential_project').value).toBe('');
  });
});
