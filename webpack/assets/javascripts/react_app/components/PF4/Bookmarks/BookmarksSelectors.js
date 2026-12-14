import { deprecate } from '../../../common/DeprecationService';

deprecate(
  'components/PF4/Bookmarks/BookmarksSelectors',
  'components/PF/Bookmarks/BookmarksSelectors',
  '5.5'
);

export * from '../../PF/Bookmarks/BookmarksSelectors';
