import { deprecate } from '../../../common/DeprecationService';

deprecate(
  'components/PF4/Helpers/useTableSort',
  'components/PF/Helpers/useTableSort',
  '5.5'
);

export * from '../../PF/Helpers/useTableSort';
