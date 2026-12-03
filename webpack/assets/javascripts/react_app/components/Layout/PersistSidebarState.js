import { useContext, useEffect } from 'react';
import { PageContext } from '@patternfly/react-core';

import { setIsNavbarCollapsed } from './LayoutSessionStorage';

// Managed PageToggleButton calls the context toggle directly, so the click
// cannot be intercepted. `width` is null until PF has measured the page, and
// isMobile is false on that first render. Only a measured desktop state is
// stored. The mobile overlay starts closed and is left out of session storage.
const PersistSidebarState = () => {
  const { isSidebarOpen, isMobile, width } = useContext(PageContext);

  useEffect(() => {
    if (width !== null && !isMobile) setIsNavbarCollapsed(!isSidebarOpen);
  }, [isSidebarOpen, isMobile, width]);

  return null;
};

export default PersistSidebarState;
