import React from 'react';
import { Modal } from '@patternfly/react-core/deprecated';
import PropTypes from 'prop-types';
import { translate as __ } from '../../../common/I18n';

import EditorView from './EditorView';
import DiffToggle from '../../DiffView/DiffToggle';
import DiffView from '../../DiffView/DiffView';

const EditorModal = ({
  changeDiffViewType,
  changeEditorValue,
  diffViewType,
  editorValue,
  previewValue,
  isMasked,
  isMaximized,
  isRendering,
  keyBinding,
  mode,
  name,
  readOnly,
  selectedView,
  template,
  theme,
  autocompletion,
  liveAutocompletion,
  title,
  toggleModal,
}) => (
  <Modal
    position="top"
    aria-labelledby="editor-modal-h4"
    ouiaId="editor-modal-component"
    id="editor-modal"
    className={`${selectedView} ${theme.toLowerCase()} editor-modal`}
    variant="primary"
    isOpen={isMaximized}
    onClose={toggleModal}
    // PF's own title and description: the header then lines the title up
    // with the close button (a custom `header` skips that layout)
    title={
      <span id="editor-modal-h4" data-ouia-component-id="editor-modal-title">
        {/* never empty: it names the modal, and an empty title collapses the
            header so the close button overlaps the editor (new templates) */}
        {title || __('Editor')}
      </span>
    }
    description={
      selectedView === 'diff' && (
        <DiffToggle
          stateView={diffViewType}
          changeState={viewType => changeDiffViewType(viewType)}
        />
      )
    }
  >
    {selectedView === 'diff' ? (
      <div id="diff-table">
        <DiffView
          oldText={template}
          newText={editorValue}
          viewType={diffViewType}
        />
      </div>
    ) : (
      <EditorView
        value={isRendering ? previewValue : editorValue}
        name={name}
        mode={isRendering ? 'text' : mode}
        theme={theme}
        keyBinding={keyBinding}
        onChange={changeEditorValue}
        readOnly={readOnly || selectedView === 'preview'}
        className="editor ace_editor_modal"
        isMasked={isMasked}
        autocompletion={autocompletion}
        liveAutocompletion={liveAutocompletion}
      />
    )}
  </Modal>
);

EditorModal.propTypes = {
  changeDiffViewType: PropTypes.func.isRequired,
  changeEditorValue: PropTypes.func.isRequired,
  diffViewType: PropTypes.string.isRequired,
  editorValue: PropTypes.string.isRequired,
  previewValue: PropTypes.string.isRequired,
  isRendering: PropTypes.bool.isRequired,
  isMasked: PropTypes.bool.isRequired,
  isMaximized: PropTypes.bool.isRequired,
  keyBinding: PropTypes.string.isRequired,
  mode: PropTypes.string.isRequired,
  name: PropTypes.string.isRequired,
  readOnly: PropTypes.bool.isRequired,
  selectedView: PropTypes.string.isRequired,
  template: PropTypes.string.isRequired,
  theme: PropTypes.string.isRequired,
  autocompletion: PropTypes.bool.isRequired,
  liveAutocompletion: PropTypes.bool.isRequired,
  title: PropTypes.string,
  toggleModal: PropTypes.func.isRequired,
};

EditorModal.defaultProps = {
  title: '',
};

export default EditorModal;
