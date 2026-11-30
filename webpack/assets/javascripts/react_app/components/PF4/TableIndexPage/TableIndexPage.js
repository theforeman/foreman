import { deprecate } from '../../../common/DeprecationService';

deprecate(
  'components/PF4/TableIndexPage/TableIndexPage',
  'components/PF/TableIndexPage/TableIndexPage',
  '5.5'
);

export { default } from '../../PF/TableIndexPage/TableIndexPage';
