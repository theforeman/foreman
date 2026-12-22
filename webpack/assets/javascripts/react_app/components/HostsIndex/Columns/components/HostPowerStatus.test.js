import React from 'react';
import { render } from '@testing-library/react';
import { Provider } from 'react-redux';
import configureMockStore from 'redux-mock-store';
import { STATUS } from '../../../../constants';
import { HostsPowerRefreshContext } from '../../HostsPowerRefreshContext';
import HostPowerStatus from './HostPowerStatus';

jest.mock('../../../../redux/API', () => ({
  APIActions: { get: payload => ({ type: 'TEST_GET', payload }) },
}));
jest.mock(
  '../../../HostDetails/DetailsCard/PowerStatus/PowerStatusIcon',
  () => () => null
);

const mockStore = configureMockStore();
const cached = {
  status: STATUS.RESOLVED,
  response: { state: 'on', title: 'Cached power status' },
};
const makeView = (store, refreshId, hostName = 'first') => (
  <Provider store={store}>
    <HostsPowerRefreshContext.Provider value={{ refreshId }}>
      <HostPowerStatus hostName={hostName} />
    </HostsPowerRefreshContext.Provider>
  </Provider>
);

const request = (hostName, refreshId) => ({
  type: 'TEST_GET',
  payload: {
    url: `/api/v2/hosts/${hostName}/power`,
    key: `HOST_POWER_STATUS_${hostName}_${refreshId}`,
  },
});

describe('HostPowerStatus', () => {
  it('uses cached status until refresh, then requests only the new key', () => {
    const store = mockStore({ API: { HOST_POWER_STATUS_first_0: cached } });
    const mounted = render(makeView(store, 0));
    mounted.getByTitle('Cached power status');
    expect(store.getActions()).toEqual([]);
    mounted.rerender(makeView(store, 0));
    expect(store.getActions()).toEqual([]);
    mounted.rerender(makeView(store, 1));
    expect(store.getActions()).toEqual([request('first', 1)]);
  });

  it('requests new hosts under their own key and does not replay the old key', () => {
    const store = mockStore({ API: {} });
    const mounted = render(makeView(store, 0));
    expect(store.getActions()).toEqual([request('first', 0)]);
    store.clearActions();
    mounted.rerender(makeView(store, 0, 'second'));
    expect(store.getActions()).toEqual([request('second', 0)]);
  });
});
