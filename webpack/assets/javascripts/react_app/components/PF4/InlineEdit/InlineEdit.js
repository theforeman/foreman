import { deprecate } from '../../../common/DeprecationService';

deprecate(
  'components/PF4/InlineEdit/InlineEdit',
  'components/PF/InlineEdit/InlineEdit',
  '5.5'
);

export { default } from '../../PF/InlineEdit/InlineEdit';
