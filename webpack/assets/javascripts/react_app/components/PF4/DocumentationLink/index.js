import { deprecate } from '../../../common/DeprecationService';

deprecate(
  'components/PF4/DocumentationLink/index',
  'components/PF/DocumentationLink/index',
  '5.5'
);

export { default } from '../../PF/DocumentationLink/index';
