import React from 'react';
import { Provider } from 'react-redux';
import thunk from 'redux-thunk';
import configureMockStore from 'redux-mock-store';
import { fireEvent, screen, render, act } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import TableIndexPage from './TableIndexPage';
import { breadcrumbBar } from '../../../components/BreadcrumbBar/BreadcrumbBar.fixtures';
import '@testing-library/jest-dom';

const controller = 'testController';
const mockStore = configureMockStore([thunk]);
const apiKey = 'API_TEST';
const store = mockStore({
  API: {
    [apiKey]: {
      response: {
        items: ['item1', 'item2'],
        can_create: true,
      },
    },
  },
  autocomplete: {
    'searchBar-testController': { url: '/test/', searchQuery: 'name=test' },
  },
  breadcrumbBar: { resourceSwitcherItems: [{ name: 'a', id: '1' }] },
});

const props = {
  apiUrl: '/api/test',
  apiOptions: { key: apiKey },
  header: 'Test Title',
  breadcrumbOptions: breadcrumbBar,
  beforeToolbarComponent: <span>I am before the toolbar</span>,
  controller,
  searchable: true,
  exportable: true,
  creatable: true,
  hasHelpPage: true,
  response: {
    response: {
      search: '',
      can_create: true,
      results: [{ item: 1 }],
      total: 1,
      per_page: 20,
      page: 1,
      subtotal: 1,
    },
  },
  children: <div>Content</div>,
  customActionButtons: [
    {
      title: 'Custom Action',
      action: { href: '/custom' },
    },
  ],
  customToolbarItems: <button>Custom button</button>,
};
Object.defineProperty(window, 'location', {
  value: { href: '/test?search=name=test' },
});
describe('TableIndexPage', () => {
  test('All props are shown', async () => {
    render(
      <Provider store={store}>
        <TableIndexPage {...props} />
      </Provider>
    );
    expect(screen.getByText('Create new').closest('a')).toHaveAttribute(
      'href',
      '/test/new'
    );
    await act(async () => {
      fireEvent.click(screen.getByLabelText('toggle action dropdown'));
    });
    expect(screen.getByText('Export').closest('a')).toHaveAttribute(
      'href',
      '/test?search=name%3Dtest&format=csv'
    );
    expect(screen.getByText('Documentation').closest('a')).toHaveAttribute(
      'href',
      '/test/help'
    );
    expect(screen.getByText('Custom Action').closest('a')).toHaveAttribute(
      'href',
      '/custom'
    );

    expect(screen.queryAllByText('I am before the toolbar')).toHaveLength(1);

    expect(screen.getByDisplayValue('name=test')).toBeInTheDocument();
    expect(screen.queryAllByText('Test Title')).toHaveLength(1);
    expect(screen.queryAllByText('Custom button')).toHaveLength(1);
  });

  test('Correct query is shown for restricted search query', async () => {
    const restrictedSearch = jest.fn();
    render(
      <Provider store={store}>
        <TableIndexPage restrictedSearchQuery={restrictedSearch} {...props} />
      </Provider>
    );
    expect(restrictedSearch).toHaveBeenCalled();
  });
  test('applies restrictedSearchQuery to bookmark searches', async () => {
    const bookmarkStore = mockStore({
      ...store.getState(),
      API: {
        ...store.getState().API,
        BOOKMARKS_TESTCONTROLLER: {
          status: 'RESOLVED',
          response: { results: [{ name: 'mine', query: 'owner = me' }] },
        },
      },
    });
    const restrictedSearch = search =>
      search ? `type = Host and (${search})` : 'type = Host';
    render(
      <Provider store={bookmarkStore}>
        <TableIndexPage
          {...props}
          updateParamsByUrl={false}
          restrictedSearchQuery={restrictedSearch}
        />
      </Provider>
    );
    await userEvent.click(screen.getByLabelText('bookmarks dropdown toggle'));
    await userEvent.click(screen.getByText('mine'));

    expect(screen.getByRole('textbox')).toHaveValue('owner = me');
    const tableSearches = bookmarkStore
      .getActions()
      .filter(({ payload }) => payload?.key === apiKey)
      .map(({ payload }) => payload.params.search);
    expect(tableSearches).toEqual([
      'type = Host',
      'type = Host and (owner = me)',
    ]);
  });
});
