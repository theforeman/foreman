import { deprecate } from '../../../common/DeprecationService';

deprecate(
  'components/common/Pf4DualList/DualListWithIds',
  'components/common/PfDualList/DualListWithIds',
  '5.5'
);

export * from '../PfDualList/DualListWithIds';
