import { deprecate } from '../../../common/DeprecationService';

deprecate(
  'components/PF4/Bookmarks/index',
  'components/PF/Bookmarks/index',
  '5.5'
);

export * from '../../PF/Bookmarks/index';
export { default } from '../../PF/Bookmarks/index';
