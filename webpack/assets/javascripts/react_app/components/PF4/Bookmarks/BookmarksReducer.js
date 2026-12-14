import { deprecate } from '../../../common/DeprecationService';

deprecate(
  'components/PF4/Bookmarks/BookmarksReducer',
  'components/PF/Bookmarks/BookmarksReducer',
  '5.5'
);

export * from '../../PF/Bookmarks/BookmarksReducer';
export { default } from '../../PF/Bookmarks/BookmarksReducer';
