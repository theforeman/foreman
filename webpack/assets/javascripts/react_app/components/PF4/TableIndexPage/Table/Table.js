import { deprecate } from '../../../../common/DeprecationService';

deprecate(
  'components/PF4/TableIndexPage/Table/Table',
  'components/PF/TableIndexPage/Table/Table',
  '5.5'
);

export * from '../../../PF/TableIndexPage/Table/Table';
