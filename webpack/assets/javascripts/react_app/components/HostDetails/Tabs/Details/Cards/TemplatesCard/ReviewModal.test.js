import React from 'react';
import { screen, within } from '@testing-library/react';
import '@testing-library/jest-dom';
import { rtlHelpers } from '../../../../../../common/rtlTestHelpers';
import API from '../../../../../../redux/API/API';
import { ReviewModal } from './ReviewModal';

const hostName = 'build.example.com';

const renderModal = async () => {
  rtlHelpers.renderWithStoreAndI18n(
    <ReviewModal
      isModalOpen
      setIsModalOpen={jest.fn()}
      template={{ id: 1, name: 'Example template', kind: 'provision' }}
      hostName={hostName}
    />
  );
  return within(await screen.findByRole('dialog'));
};

describe('ReviewModal', () => {
  it('shows the server message when the provisioning token has expired', async () => {
    const message = `unattended: provisioning token for host ${hostName} expired`;
    API.get.mockRejectedValueOnce({
      response: { status: 401, data: `${message}\n` },
    });

    const modal = await renderModal();

    expect(await modal.findByText(message)).toBeInTheDocument();
  });

  it('shows a preview error when the server returns an empty response body', async () => {
    API.get.mockRejectedValueOnce({ response: { status: 405, data: '' } });

    const modal = await renderModal();

    expect(
      await modal.findByText('Unable to load provisioning template')
    ).toBeInTheDocument();
  });
});
