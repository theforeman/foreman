import { deprecate } from '../../../common/DeprecationService';
import { PfDualList } from '../PfDualList';

deprecate(
  'components/common/Pf4DualList',
  'PfDualList from components/common/PfDualList',
  '5.5'
);

export const Pf4DualList = PfDualList;
