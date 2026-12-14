import { deprecate } from '../../../../common/DeprecationService';

deprecate(
  'components/PF4/TableIndexPage/Table/DeleteModal',
  'components/PF/TableIndexPage/Table/DeleteModal',
  '5.5'
);

export * from '../../../PF/TableIndexPage/Table/DeleteModal';
