import React from 'react';
import { IntlProvider } from 'react-intl';
import { fireEvent, render, screen } from '@testing-library/react';
import '@testing-library/jest-dom';
import PersonalAccessTokensList from './index';

const token = {
  id: 1,
  name: 'automation',
  created_at: '2026-01-01T00:00:00Z',
  expires_at: '2026-02-01T00:00:00Z',
  last_used_at: null,
  user_id: 1,
  'revoked?': true,
  'active?': false,
};

test('offers to clear inactive personal access tokens', () => {
  const onClearInactive = jest.fn();
  render(
    <IntlProvider locale="en">
      <PersonalAccessTokensList
        title="Inactive Personal Access Tokens"
        tokens={[token]}
        onClearInactive={onClearInactive}
        deletable
      />
    </IntlProvider>
  );

  fireEvent.click(screen.getByRole('button', { name: 'Clear inactive tokens' }));

  expect(onClearInactive).toHaveBeenCalled();
});
