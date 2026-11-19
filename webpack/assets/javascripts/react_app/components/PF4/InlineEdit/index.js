import { deprecate } from '../../../common/DeprecationService';

deprecate(
  'components/PF4/InlineEdit/index',
  'components/PF/InlineEdit/index',
  '5.5'
);

export { default } from '../../PF/InlineEdit/index';
