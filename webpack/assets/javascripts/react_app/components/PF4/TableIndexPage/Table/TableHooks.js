import { deprecate } from '../../../../common/DeprecationService';

deprecate(
  'components/PF4/TableIndexPage/Table/TableHooks',
  'components/PF/TableIndexPage/Table/TableHooks',
  '5.5'
);

export * from '../../../PF/TableIndexPage/Table/TableHooks';
