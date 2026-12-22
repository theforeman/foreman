import React, { useContext } from 'react';
import { useSelector } from 'react-redux';
import PropTypes from 'prop-types';
import { useAPI } from '../../../../common/hooks/API/APIHooks';
import { selectAPIResponse } from '../../../../redux/API/APISelectors';
import { HostsPowerRefreshContext } from '../../HostsPowerRefreshContext';
import PowerStatusIcon from '../../../HostDetails/DetailsCard/PowerStatus/PowerStatusIcon';

const HostPowerStatusRequest = ({ hostName, requestKey }) => {
  const existingResponse = useSelector(state =>
    selectAPIResponse(state, requestKey)
  );
  const useExistingResponse = !!existingResponse.state;
  const response = useAPI(
    useExistingResponse ? null : 'get',
    `/api/v2/hosts/${hostName}/power`,
    {
      key: requestKey,
    }
  );
  const { state, statusText, title } =
    (useExistingResponse ? existingResponse : response.response) || {};
  const tooltipText = state === 'na' ? `${title} - ${statusText}` : title;

  return (
    <span title={tooltipText}>
      <PowerStatusIcon state={state} responseStatus={response.status} />
    </span>
  );
};

HostPowerStatusRequest.propTypes = {
  hostName: PropTypes.string.isRequired,
  requestKey: PropTypes.string.isRequired,
};

const HostPowerStatus = ({ hostName }) => {
  const { refreshId } = useContext(HostsPowerRefreshContext);
  const requestKey = `HOST_POWER_STATUS_${hostName}_${refreshId}`;
  // useAPI retains its key in state. Remount the hook owner instead of
  // dispatching with the previous key while its synchronization effect runs.
  return (
    <HostPowerStatusRequest
      key={requestKey}
      requestKey={requestKey}
      hostName={hostName}
    />
  );
};

HostPowerStatus.propTypes = {
  hostName: PropTypes.string.isRequired,
};

export default HostPowerStatus;
