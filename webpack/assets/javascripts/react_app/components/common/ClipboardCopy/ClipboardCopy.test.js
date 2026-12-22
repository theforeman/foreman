import React from 'react';
import { act, fireEvent, render, screen } from '@testing-library/react';

import ClipboardCopy from './index';
import NewPersonalAccessToken from '../../users/PersonalAccessTokens/NewPersonalAccessToken';

const copyButton = () =>
  screen.getByRole('button', { name: 'Copy to clipboard' });

describe.each([
  [
    'initial configuration command',
    'echo first\necho second',
    text => <ClipboardCopy text={text} textareaProps={{ readOnly: true }} />,
  ],
  [
    'new personal access token',
    'dummy-token-value',
    text => (
      <NewPersonalAccessToken
        newPersonalAccessToken={text}
        onDismiss={jest.fn()}
      />
    ),
  ],
])('%s', (_label, text, renderControl) => {
  const clipboardDescriptor = Object.getOwnPropertyDescriptor(
    navigator,
    'clipboard'
  );
  const execCommandDescriptor = Object.getOwnPropertyDescriptor(
    document,
    'execCommand'
  );
  const setClipboard = value =>
    Object.defineProperty(navigator, 'clipboard', {
      configurable: true,
      value,
    });
  const clickCopy = async () => {
    await act(async () => fireEvent.click(copyButton()));
  };

  let legacyCopy;
  beforeEach(() => {
    legacyCopy = jest.fn(() => {
      expect(
        document.querySelector('textarea[readonly][style*=position]').value
      ).toBe(text);
      return true;
    });
    Object.defineProperty(document, 'execCommand', {
      configurable: true,
      value: legacyCopy,
    });
    render(renderControl(text));
  });

  afterEach(() => {
    if (clipboardDescriptor)
      Object.defineProperty(navigator, 'clipboard', clipboardDescriptor);
    else delete navigator.clipboard;

    if (execCommandDescriptor)
      Object.defineProperty(document, 'execCommand', execCommandDescriptor);
    else delete document.execCommand;
  });

  it('uses the native clipboard when available', async () => {
    const writeText = jest.fn().mockResolvedValue();
    setClipboard({ writeText });
    await clickCopy();
    expect(writeText).toHaveBeenCalledWith(text);
    expect(legacyCopy).not.toHaveBeenCalled();
  });

  it('copies when the Clipboard API is unavailable', async () => {
    setClipboard(undefined);
    await clickCopy();
    expect(legacyCopy).toHaveBeenCalledWith('copy');
    expect(
      document.querySelector('textarea[readonly][style*=position]')
    ).toBeNull();
  });

  it('copies when the Clipboard API rejects the write', async () => {
    const writeText = jest.fn().mockRejectedValue(new Error('Not allowed'));
    setClipboard({ writeText });
    await clickCopy();
    expect(writeText).toHaveBeenCalledWith(text);
    expect(legacyCopy).toHaveBeenCalledWith('copy');
    expect(
      document.querySelector('textarea[readonly][style*=position]')
    ).toBeNull();
  });
});
