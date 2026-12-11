import React from 'react';
import PropTypes from 'prop-types';
import {
  Button,
  MenuToggle,
  TextInputGroup,
  TextInputGroupMain,
  TextInputGroupUtilities,
} from '@patternfly/react-core';
import { TimesIcon } from '@patternfly/react-icons';
import { translate as __ } from '../../../common/I18n';

export const LabeledTypeaheadToggle = ({
  ouiaId,
  toggleId,
  toggleWidth,
  toggleRef,
  toggleAriaLabel,
  inputAriaLabel,
  listboxId,
  activeDescendantId,
  isOpen,
  inputValue,
  onToggleClick,
  onInputClick,
  onTextInputChange,
  onInputKeyDown,
  onClear,
  isDisabled,
  placeholder,
}) => (
  <MenuToggle
    ref={toggleRef}
    id={toggleId}
    variant="typeahead"
    ouiaId={ouiaId}
    aria-label={toggleAriaLabel}
    onClick={onToggleClick}
    isExpanded={isOpen}
    isDisabled={isDisabled}
    isFullWidth={!toggleWidth}
    {...(toggleWidth && { style: { width: toggleWidth } })}
  >
    <TextInputGroup isPlain isDisabled={isDisabled}>
      <TextInputGroupMain
        value={inputValue}
        placeholder={placeholder}
        aria-label={inputAriaLabel}
        onClick={onInputClick}
        onChange={onTextInputChange}
        onKeyDown={onInputKeyDown}
        autoComplete="off"
        role="combobox"
        isExpanded={isOpen}
        aria-controls={listboxId}
        {...(activeDescendantId && {
          'aria-activedescendant': activeDescendantId,
        })}
      />
      {inputValue && !isDisabled && (
        <TextInputGroupUtilities>
          <Button
            variant="plain"
            aria-label={__('Clear input value')}
            ouiaId={`${listboxId}-clear`}
            onClick={onClear}
            icon={<TimesIcon />}
          />
        </TextInputGroupUtilities>
      )}
    </TextInputGroup>
  </MenuToggle>
);

LabeledTypeaheadToggle.propTypes = {
  ouiaId: PropTypes.string.isRequired,
  toggleId: PropTypes.string,
  toggleWidth: PropTypes.string,
  toggleRef: PropTypes.oneOfType([PropTypes.func, PropTypes.object]).isRequired,
  toggleAriaLabel: PropTypes.string.isRequired,
  inputAriaLabel: PropTypes.string.isRequired,
  listboxId: PropTypes.string.isRequired,
  activeDescendantId: PropTypes.string,
  isOpen: PropTypes.bool.isRequired,
  inputValue: PropTypes.string,
  onToggleClick: PropTypes.func.isRequired,
  onInputClick: PropTypes.func.isRequired,
  onTextInputChange: PropTypes.func.isRequired,
  onInputKeyDown: PropTypes.func.isRequired,
  onClear: PropTypes.func.isRequired,
  isDisabled: PropTypes.bool,
  placeholder: PropTypes.string,
};

LabeledTypeaheadToggle.defaultProps = {
  toggleId: undefined,
  toggleWidth: undefined,
  isDisabled: false,
  placeholder: undefined,
  activeDescendantId: undefined,
  inputValue: '',
};
