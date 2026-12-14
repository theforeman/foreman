import { deprecate } from '../../../common/DeprecationService';

deprecate(
  'components/PF4/TableIndexPage/ActionButtons',
  'components/PF/TableIndexPage/ActionButtons',
  '5.5'
);

export * from '../../PF/TableIndexPage/ActionButtons';
