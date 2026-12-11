import React from 'react';
import PropTypes from 'prop-types';
import { Select, SelectList, SelectOption } from '@patternfly/react-core';
import { sprintf, translate as __ } from '../../../common/I18n';
import {
  DEFAULT_MAX_MENU_HEIGHT,
  TYPEAHEAD_NO_RESULTS_VALUE,
} from './LabeledTypeaheadSelectConstants';
import { useLabeledTypeahead } from './useLabeledTypeahead';
import { LabeledTypeaheadToggle } from './LabeledTypeaheadToggle';

/**
 * Single typeahead select based on the PF6 composable typeahead example.
 * Unlike the react-templates TypeaheadSelect it lets us label the text input,
 * so multiple typeaheads on one form stay distinguishable.
 */
export const LabeledTypeaheadSelect = ({
  ouiaId,
  inputAriaLabel,
  toggleAriaLabel,
  options,
  selectedLabel,
  onSelect,
  onClear,
  isDisabled,
  placeholder,
  toggleId,
  toggleWidth,
  popperProps,
  maxMenuHeight,
}) => {
  const typeahead = useLabeledTypeahead({
    options,
    selectedLabel,
    onSelect,
    onClear,
  });
  const { isOpen, filteredOptions, focusedItemIndex } = typeahead;
  const listboxId = `${ouiaId}-listbox`;
  const optionId = value => `${ouiaId}-option-${value}`;
  const focusedOption = filteredOptions[focusedItemIndex];

  return (
    <Select
      ouiaId={`${ouiaId}-menu`}
      className="without_select2"
      variant="typeahead"
      isOpen={isOpen}
      onOpenChange={newIsOpen => !newIsOpen && typeahead.closeMenu()}
      onSelect={(_event, value) =>
        value !== TYPEAHEAD_NO_RESULTS_VALUE && typeahead.selectOption(value)
      }
      toggle={toggleRef => (
        <LabeledTypeaheadToggle
          ouiaId={ouiaId}
          toggleId={toggleId}
          toggleWidth={toggleWidth}
          isDisabled={isDisabled}
          placeholder={placeholder}
          toggleRef={toggleRef}
          toggleAriaLabel={toggleAriaLabel}
          inputAriaLabel={inputAriaLabel}
          listboxId={listboxId}
          activeDescendantId={focusedOption && optionId(focusedOption.value)}
          isOpen={isOpen}
          inputValue={typeahead.inputValue}
          onToggleClick={() =>
            isOpen ? typeahead.closeMenu() : typeahead.setIsOpen(true)
          }
          onInputClick={() => typeahead.setIsOpen(!isOpen)}
          onTextInputChange={typeahead.onTextInputChange}
          onInputKeyDown={typeahead.onInputKeyDown}
          onClear={typeahead.clearInput}
        />
      )}
      popperProps={popperProps}
      maxMenuHeight={maxMenuHeight}
      isScrollable
    >
      <SelectList id={listboxId}>
        {filteredOptions.length ? (
          filteredOptions.map((option, index) => (
            <SelectOption
              key={option.value}
              id={optionId(option.value)}
              value={option.value}
              isFocused={index === focusedItemIndex}
              isSelected={option.label === selectedLabel}
              icon={option.icon}
              description={option.description}
            >
              {option.label}
            </SelectOption>
          ))
        ) : (
          <SelectOption value={TYPEAHEAD_NO_RESULTS_VALUE} isAriaDisabled>
            {sprintf(__('No results found for "%s"'), typeahead.filterValue)}
          </SelectOption>
        )}
      </SelectList>
    </Select>
  );
};

LabeledTypeaheadSelect.propTypes = {
  ouiaId: PropTypes.string.isRequired,
  inputAriaLabel: PropTypes.string.isRequired,
  toggleAriaLabel: PropTypes.string.isRequired,
  options: PropTypes.arrayOf(
    PropTypes.shape({
      value: PropTypes.oneOfType([PropTypes.string, PropTypes.number])
        .isRequired,
      label: PropTypes.string.isRequired,
      icon: PropTypes.node,
      description: PropTypes.node,
    })
  ).isRequired,
  selectedLabel: PropTypes.string,
  onSelect: PropTypes.func.isRequired,
  onClear: PropTypes.func,
  isDisabled: PropTypes.bool,
  placeholder: PropTypes.string,
  toggleId: PropTypes.string,
  toggleWidth: PropTypes.string,
  popperProps: PropTypes.object,
  maxMenuHeight: PropTypes.string,
};

LabeledTypeaheadSelect.defaultProps = {
  selectedLabel: '',
  onClear: undefined,
  isDisabled: false,
  placeholder: undefined,
  toggleId: undefined,
  toggleWidth: undefined,
  popperProps: undefined,
  maxMenuHeight: DEFAULT_MAX_MENU_HEIGHT,
};
