import { deprecate } from '../../../common/DeprecationService';

deprecate(
  'components/PF4/Bookmarks/Bookmarks',
  'components/PF/Bookmarks/Bookmarks',
  '5.5'
);

export { default } from '../../PF/Bookmarks/Bookmarks';
