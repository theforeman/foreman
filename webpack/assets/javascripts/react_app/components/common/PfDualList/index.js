import React from 'react';
import { DualListSelector } from '@patternfly/react-core/deprecated';
import { translate as __ } from '../../../common/I18n';

export const PfDualList = props => (
  <DualListSelector
    availableOptionsTitle={__('Available options')}
    chosenOptionsTitle={__('Chosen options')}
    {...props}
  />
);
