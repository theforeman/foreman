import { deprecate } from '../../../common/DeprecationService';

deprecate(
  'components/PF4/Bookmarks/BookmarksActions',
  'components/PF/Bookmarks/BookmarksActions',
  '5.5'
);

export * from '../../PF/Bookmarks/BookmarksActions';
