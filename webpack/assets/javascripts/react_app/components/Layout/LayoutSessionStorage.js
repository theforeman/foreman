import { getValue, setValue } from '../../common/SessionStorage';

// key of the old layout's nav state (pinnedPath is no longer used); kept so the
// collapsed state already stored in a session carries over
const NAV_STATE_KEY = `["navCollapsed","pinnedPath"]`;

export const getIsNavbarCollapsed = () =>
  !!getValue(NAV_STATE_KEY)?.navCollapsed;

export const setIsNavbarCollapsed = navCollapsed => {
  const stored = getValue(NAV_STATE_KEY) ?? {};
  setValue(NAV_STATE_KEY, { ...stored, navCollapsed });
};
