import { deprecate } from '../../../../common/DeprecationService';

deprecate(
  'components/PF4/TableIndexPage/Table/helpers',
  'components/PF/TableIndexPage/Table/helpers',
  '5.5'
);

export * from '../../../PF/TableIndexPage/Table/helpers';
