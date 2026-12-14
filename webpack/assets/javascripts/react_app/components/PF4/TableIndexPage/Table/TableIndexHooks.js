import { deprecate } from '../../../../common/DeprecationService';

deprecate(
  'components/PF4/TableIndexPage/Table/TableIndexHooks',
  'components/PF/TableIndexPage/Table/TableIndexHooks',
  '5.5'
);

export * from '../../../PF/TableIndexPage/Table/TableIndexHooks';
