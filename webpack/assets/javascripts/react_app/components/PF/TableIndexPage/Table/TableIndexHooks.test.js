import { act, renderHook } from '@testing-library/react';
import { useSetParamsAndApiAndSearch } from './TableIndexHooks';

const mockPush = jest.fn();
jest.mock('react-router-dom', () => ({
  useHistory: () => ({ push: mockPush }),
}));

const restrict = search =>
  search ? `type = Host and (${search})` : 'type = Host';
const toAPIParams = params => ({ ...params, search: restrict(params.search) });

describe('useSetParamsAndApiAndSearch', () => {
  beforeEach(() => mockPush.mockClear());

  const setup = extra => {
    const setAPIOptions = jest.fn();
    const updateSearchQuery = jest.fn();
    const { result } = renderHook(() =>
      useSetParamsAndApiAndSearch({
        defaultParams: { search: '' },
        apiOptions: { key: 'KEY' },
        setAPIOptions,
        updateSearchQuery,
        ...extra,
      })
    );
    return { result, setAPIOptions, updateSearchQuery };
  };

  it('sends params unchanged without a mapper', () => {
    const { result, setAPIOptions, updateSearchQuery } = setup();
    act(() => result.current.setSearch({ search: 'name=a', page: 1 }));
    expect(setAPIOptions).toHaveBeenCalledWith({
      key: 'KEY',
      params: { search: 'name=a', page: 1 },
    });
    expect(updateSearchQuery).toHaveBeenCalledWith('name=a');
  });

  it('maps only the API and bulk queries, not the url or params state', () => {
    const { result, setAPIOptions, updateSearchQuery } = setup({
      toAPIParams,
    });
    act(() => result.current.setSearch({ search: 'name=a', page: 1 }));
    expect(setAPIOptions).toHaveBeenCalledWith({
      key: 'KEY',
      params: { search: 'type = Host and (name=a)', page: 1 },
    });
    expect(updateSearchQuery).toHaveBeenCalledWith('type = Host and (name=a)');
    expect(result.current.params).toEqual({ search: 'name=a', page: 1 });
    expect(mockPush.mock.calls[0][0].search).toContain('search=name%3Da');
  });
});
