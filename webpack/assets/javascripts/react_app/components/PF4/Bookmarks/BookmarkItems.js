import { deprecate } from '../../../common/DeprecationService';

deprecate(
  'components/PF4/Bookmarks/BookmarkItems',
  'components/PF/Bookmarks/BookmarkItems',
  '5.5'
);

export * from '../../PF/Bookmarks/BookmarkItems';
