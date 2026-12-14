import { deprecate } from '../../../common/DeprecationService';

deprecate(
  'components/PF4/BreadcrumbSwitcher/index',
  'components/PF/BreadcrumbSwitcher/index',
  '5.5'
);

export { default } from '../../PF/BreadcrumbSwitcher/index';
