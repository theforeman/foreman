import { deprecate } from '../../../common/DeprecationService';

deprecate(
  'components/PF4/InlineEdit/InlineTextInput',
  'components/PF/InlineEdit/InlineTextInput',
  '5.5'
);

export { default } from '../../PF/InlineEdit/InlineTextInput';
