import React from 'react';
import { Provider } from 'react-redux';
import thunk from 'redux-thunk';
import configureMockStore from 'redux-mock-store';
import { fireEvent, screen, render, act } from '@testing-library/react';
import '@testing-library/jest-dom';

import { Table } from './Table';

const mockStore = configureMockStore([thunk]);
const store = mockStore({});
const columns = {
  name: { title: 'Name' },
  email: { title: 'Email' },
  role: { title: 'Role' },
};

const results = [
  { id: 1, name: 'John Doe', email: 'johndoe@example.com', role: 'Admin' },
  { id: 2, name: 'Jane Smith', email: 'janesmith@example.com', role: 'User' },
];

const setParams = jest.fn();
const refreshData = jest.fn();

describe('Table', () => {
  test('renders column names and result data', () => {
    render(
      <Provider store={store}>
        <Table
          columns={columns}
          params={{ page: 1, perPage: 10, order: '' }}
          setParams={setParams}
          refreshData={refreshData}
          results={results}
          url="/users"
          isPending={false}
        />
      </Provider>
    );

    // Check that column names are displayed
    expect(screen.getByText('Name')).toBeInTheDocument();
    expect(screen.getByText('Email')).toBeInTheDocument();
    expect(screen.getByText('Role')).toBeInTheDocument();

    // Check that result data is displayed
    expect(screen.getByText('John Doe')).toBeInTheDocument();
    expect(screen.getByText('johndoe@example.com')).toBeInTheDocument();
    expect(screen.getByText('Admin')).toBeInTheDocument();
    expect(screen.getByText('Jane Smith')).toBeInTheDocument();
    expect(screen.getByText('janesmith@example.com')).toBeInTheDocument();
    expect(screen.getByText('User')).toBeInTheDocument();
  });

  test('calls setParams with sort order when column header is clicked', async () => {
    render(
      <Provider store={store}>
        <Table
          columns={{ ...columns, name: { ...columns.name, isSorted: true } }}
          params={{ page: 1, perPage: 10, order: '' }}
          setParams={setParams}
          refreshData={refreshData}
          results={results}
          url="/users"
          isPending={false}
        />
      </Provider>
    );
    fireEvent.click(screen.getByRole('button', { name: 'Name' }));
    expect(setParams).toHaveBeenCalledWith({
      order: 'name desc',
      page: 1,
      perPage: 10,
    });
    fireEvent.click(screen.getByRole('button', { name: 'Name' }));
    expect(setParams).toHaveBeenCalledWith({
      order: 'name asc',
      page: 1,
      perPage: 10,
    });
  });

  test('sorts by the weight-ordered column key, not Object.keys order', () => {
    setParams.mockClear();
    const weightedColumns = {
      name: { title: 'Name', isSorted: true, weight: 2 },
      email: { title: 'Email', isSorted: true, weight: 1 },
    };

    render(
      <Provider store={store}>
        <Table
          columns={weightedColumns}
          params={{ page: 1, perPage: 10, order: '' }}
          setParams={setParams}
          refreshData={refreshData}
          results={results}
          url="/users"
          isPending={false}
        />
      </Provider>
    );

    fireEvent.click(screen.getByRole('button', { name: 'Email' }));
    expect(setParams).toHaveBeenCalledWith({
      order: 'email desc',
      page: 1,
      perPage: 10,
    });
  });

  test('shows delete modal when delete button is clicked', async () => {
    const onDeleteClick = jest.fn();
    const resultWithDeleteButton = { ...results[0], can_delete: true };

    render(
      <Provider store={store}>
        <Table
          columns={columns}
          params={{ page: 1, perPage: 10, order: '' }}
          setParams={setParams}
          refreshData={refreshData}
          results={[resultWithDeleteButton]}
          isDeleteable={true}
          onDeleteClick={onDeleteClick}
          url="/users"
          isPending={false}
        />
      </Provider>
    );

    fireEvent.click(screen.getByLabelText('Kebab toggle'));
    fireEvent.click(screen.getByText('Delete'));
    expect(
      screen.getByText('You are about to delete John Doe. Are you sure?')
    ).toBeInTheDocument();
    fireEvent.click(screen.getByText('Delete'));
    await act(async () => {
      jest.advanceTimersByTime(1000); // to handle pf4 table actions popover
    });
  });

  test('disables delete button when item cannot be deleted', async () => {
    const resultWithDeleteButton = { ...results[0], can_delete: false };

    render(
      <Provider store={store}>
        <Table
          columns={columns}
          params={{ page: 1, perPage: 10, order: '' }}
          setParams={setParams}
          refreshData={refreshData}
          results={[resultWithDeleteButton]}
          isDeleteable={true}
          url="/users"
          isPending={false}
        />
      </Provider>
    );
    fireEvent.click(screen.getByLabelText('Kebab toggle'));
    expect(screen.getByRole('menuitem', { name: 'Delete' })).toHaveAttribute(
      'aria-disabled',
      'true'
    );
    await act(async () => {
      jest.advanceTimersByTime(1000); // to handle pf4 table actions popover
    });
  });

  test('no actions button when there are no actions', () => {
    const resultWithDeleteButton = { ...results[0], can_delete: true };

    render(
      <Provider store={store}>
        <Table
          columns={columns}
          params={{ page: 1, perPage: 10, order: '' }}
          setParams={setParams}
          refreshData={refreshData}
          results={[resultWithDeleteButton]}
          isDeleteable={true}
          url="/users"
          isPending={false}
        />
      </Provider>
    );
    expect(screen.queryAllByText('Kebab toggle')).toHaveLength(0);
  });

  test('show error and not the table on error', () => {
    render(
      <Provider store={store}>
        <Table
          columns={columns}
          params={{ page: 1, perPage: 10, order: '' }}
          setParams={setParams}
          refreshData={refreshData}
          results={results}
          errorMessage="Error test"
          isDeleteable={true}
          url="/users"
          isPending={false}
        />
      </Provider>
    );
    expect(screen.queryAllByText('John')).toHaveLength(0);
    expect(screen.queryAllByText('items')).toHaveLength(0);
    expect(screen.queryAllByText('Error test')).toHaveLength(1);
  });
  test('show empty state', () => {
    render(
      <Provider store={store}>
        <Table
          columns={columns}
          params={{ page: 1, perPage: 10, order: '' }}
          setParams={setParams}
          refreshData={refreshData}
          results={[]}
          errorMessage="Empty test"
          isDeleteable={true}
          url="/users"
          isPending={false}
        />
      </Provider>
    );
    expect(screen.queryAllByText('items')).toHaveLength(0);
    expect(screen.queryAllByText('Empty test')).toHaveLength(1);
    expect(screen.queryAllByText('Loading...')).toHaveLength(0);
  });
  test('show empty state while loading', () => {
    render(
      <Provider store={store}>
        <Table
          columns={columns}
          params={{ page: 1, perPage: 10, order: '' }}
          setParams={setParams}
          refreshData={refreshData}
          results={[]}
          isDeleteable={true}
          url="/users"
          isPending={true}
        />
      </Provider>
    );
    expect(screen.queryAllByText('items')).toHaveLength(0);
    expect(screen.queryAllByText('No Results')).toHaveLength(0);
    expect(screen.queryAllByText('Loading...')).toHaveLength(1);
  });

  test('uses result.id as React key for table rows', () => {
    const { container } = render(
      <Provider store={store}>
        <Table
          columns={columns}
          params={{ page: 1, perPage: 10, order: '' }}
          setParams={setParams}
          refreshData={refreshData}
          results={results}
          url="/users"
          isPending={false}
        />
      </Provider>
    );

    // Find all table rows (excluding header row)
    const rows = container.querySelectorAll('tbody tr');
    expect(rows).toHaveLength(2);

    // Verify first row uses result.id as key
    expect(rows[0]).toHaveAttribute('data-ouia-component-id', 'table-row-1');

    // Verify second row uses result.id as key
    expect(rows[1]).toHaveAttribute('data-ouia-component-id', 'table-row-2');
  });

  test('uses idColumn prop for React key when provided', () => {
    const customResults = [
      {
        custom_id: 'abc-123',
        name: 'John Doe',
        email: 'johndoe@example.com',
        role: 'Admin',
      },
      {
        custom_id: 'xyz-456',
        name: 'Jane Smith',
        email: 'janesmith@example.com',
        role: 'User',
      },
    ];

    const { container } = render(
      <Provider store={store}>
        <Table
          columns={columns}
          params={{ page: 1, perPage: 10, order: '' }}
          setParams={setParams}
          refreshData={refreshData}
          results={customResults}
          idColumn="custom_id"
          url="/users"
          isPending={false}
        />
      </Provider>
    );

    const rows = container.querySelectorAll('tbody tr');
    expect(rows).toHaveLength(2);

    // Verify rows use custom_id as key
    expect(rows[0]).toHaveAttribute(
      'data-ouia-component-id',
      'table-row-abc-123'
    );
    expect(rows[1]).toHaveAttribute(
      'data-ouia-component-id',
      'table-row-xyz-456'
    );
  });

  test('keys remain stable when results are reordered', () => {
    const sortedResults = [
      {
        id: 2,
        name: 'Jane Smith',
        email: 'janesmith@example.com',
        role: 'User',
      },
      { id: 1, name: 'John Doe', email: 'johndoe@example.com', role: 'Admin' },
    ];

    const { container, rerender } = render(
      <Provider store={store}>
        <Table
          columns={columns}
          params={{ page: 1, perPage: 10, order: '' }}
          setParams={setParams}
          refreshData={refreshData}
          results={results}
          url="/users"
          isPending={false}
        />
      </Provider>
    );

    // Check initial order
    let rows = container.querySelectorAll('tbody tr');
    expect(rows[0]).toHaveAttribute('data-ouia-component-id', 'table-row-1');
    expect(rows[1]).toHaveAttribute('data-ouia-component-id', 'table-row-2');

    // Re-render with sorted results
    rerender(
      <Provider store={store}>
        <Table
          columns={columns}
          params={{ page: 1, perPage: 10, order: 'name desc' }}
          setParams={setParams}
          refreshData={refreshData}
          results={sortedResults}
          url="/users"
          isPending={false}
        />
      </Provider>
    );

    // After sort, keys should follow the data
    rows = container.querySelectorAll('tbody tr');
    expect(rows[0]).toHaveAttribute('data-ouia-component-id', 'table-row-2');
    expect(rows[1]).toHaveAttribute('data-ouia-component-id', 'table-row-1');
  });

  test('uses a string data-label when column title is a React node', () => {
    const columnsWithReactTitle = {
      type: {
        title: <span title="Image mode / package mode">Type</span>,
      },
    };
    const typeResults = [{ id: 1, type: 'Image mode' }];

    const { container } = render(
      <Provider store={store}>
        <Table
          columns={columnsWithReactTitle}
          params={{ page: 1, perPage: 10, order: '' }}
          setParams={setParams}
          refreshData={refreshData}
          results={typeResults}
          url="/users"
          isPending={false}
        />
      </Provider>
    );

    const typeCell = container.querySelector('td[data-label]');
    expect(typeCell).toHaveAttribute('data-label', 'Type');
    expect(typeCell.getAttribute('data-label')).not.toBe('[object Object]');
    expect(
      screen.getByRole('columnheader', { name: 'Type' })
    ).toBeInTheDocument();
  });

  test('applies wrap and nowrap header modifiers from the column title', () => {
    const mixedColumns = {
      name: { title: 'Name' },
      hostgroup: { title: 'Host group' },
      cve: { title: 'Content view environments' },
      truncated: { title: 'Always truncated', headerModifier: 'truncate' },
    };
    const { container } = render(
      <Provider store={store}>
        <Table
          columns={mixedColumns}
          params={{ page: 1, perPage: 10, order: '' }}
          setParams={setParams}
          refreshData={refreshData}
          results={[{ id: 1, name: 'a', hostgroup: 'b', cve: 'c', truncated: 'd' }]}
          url="/users"
          isPending={false}
        />
      </Provider>
    );
    const headers = container.querySelectorAll('thead th');
    const nameTh = [...headers].find(th => th.getAttribute('aria-label') === 'Name');
    const hgTh = [...headers].find(
      th => th.getAttribute('aria-label') === 'Host group'
    );
    const cveTh = [...headers].find(
      th => th.getAttribute('aria-label') === 'Content view environments'
    );
    const truncatedTh = [...headers].find(
      th => th.getAttribute('aria-label') === 'Always truncated'
    );
    expect(nameTh).toHaveClass('pf-m-nowrap');
    expect(hgTh).toHaveClass('pf-m-wrap');
    expect(cveTh).toHaveClass('pf-m-wrap');
    expect(truncatedTh).toHaveClass('pf-m-truncate');
    expect(hgTh).toHaveStyle({ maxWidth: '12ch' });
    expect(cveTh).toHaveStyle({ maxWidth: '12ch' });
    expect(truncatedTh).toHaveStyle({ maxWidth: '16ch' });
  });

  test('applies wrap and truncate cell modifiers from the column definition', () => {
    const mixedColumns = {
      name: { title: 'Name', cellModifier: 'breakWord' },
      comment: { title: 'Comment', cellModifier: 'truncate' },
      role: { title: 'Role' },
    };
    const { container } = render(
      <Provider store={store}>
        <Table
          columns={mixedColumns}
          params={{ page: 1, perPage: 10, order: '' }}
          setParams={setParams}
          refreshData={refreshData}
          results={[
            {
              id: 1,
              name: 'a.very.long.example.com',
              comment: 'a long comment',
              role: 'Admin',
            },
          ]}
          url="/users"
          isPending={false}
        />
      </Provider>
    );
    const nameTd = container.querySelector('td[data-label="Name"]');
    const commentTd = container.querySelector('td[data-label="Comment"]');
    const roleTd = container.querySelector('td[data-label="Role"]');
    expect(nameTd).toHaveClass('pf-m-break-word');
    expect(commentTd).toHaveClass('pf-m-truncate');
    expect(roleTd).toHaveClass('pf-m-wrap');
  });

  test('applies column className to header and body cells', () => {
    const { container } = render(
      <Provider store={store}>
        <Table
          columns={{
            name: { title: 'Name', className: 'hosts-index-type-column' },
          }}
          params={{ page: 1, perPage: 10, order: '' }}
          setParams={setParams}
          refreshData={refreshData}
          results={[{ id: 1, name: 'a' }]}
          url="/users"
          isPending={false}
        />
      </Provider>
    );
    expect(
      [...container.querySelectorAll('thead th')].find(
        th => th.getAttribute('aria-label') === 'Name'
      )
    ).toHaveClass('hosts-index-type-column');
    expect(container.querySelector('td[data-label="Name"]')).toHaveClass(
      'hosts-index-type-column'
    );
  });
});
