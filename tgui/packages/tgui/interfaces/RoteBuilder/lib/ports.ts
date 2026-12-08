 import {
   FLAG_ANY,
   FLAG_ATOM,
   FLAG_LIST,
   FLAG_MOB,
   FLAG_NUMBER,
   FLAG_OBJ,
   FLAG_ORIGIN,
   FLAG_PARENT_TYPES,
   FLAG_PATTERN,
   FLAG_REQUIRED_FLAGS,
   FLAG_SINGLE,
   FLAG_SINGLE_OR_LIST,
   FLAG_STRING,
   FLAG_STRING_OR_NUMBER,
   FLAG_TRIGGER,
   FLAG_TURF,
   PRIMARY_ACTIVATE_KEYS,
 } from './constants';
import type { ExtendablePortGroup, NodeData, PortData, PortDir } from './types';

// Any changes to this function should be reflected in
// code\__DEFINES\~~crimson_defines\rote_builder\datatypes.dm\#define MAGICK_DATATYPES_VALID
export const validLink = (output: PortData, input: PortData): boolean => {
  if ((output.type & FLAG_REQUIRED_FLAGS) !== (input.type & FLAG_REQUIRED_FLAGS)) {
    return false;
  }
  return (input.type & ~output.type & FLAG_PARENT_TYPES) === 0;
};
export const isTriggerPort = (port: PortData) => (port.type & FLAG_TRIGGER) !== 0;
export const isOptionalPort = (port: PortData) => !!port.optional;
export const isPrimaryActivatePort = (port: PortData) => PRIMARY_ACTIVATE_KEYS.includes(port.id);
export const isNumberPort = (port: PortData) => (port.type & FLAG_NUMBER) !== 0;
export const isStringPort = (port: PortData) => (port.type & FLAG_STRING) !== 0;
export const isSinglePort = (port: PortData) => (port.type & FLAG_SINGLE) === FLAG_SINGLE;
export const isListPort = (port: PortData) => (port.type & FLAG_LIST) === FLAG_LIST;
// Accepts either a single value or a list
export const isSingleOrListPort = (port: PortData) =>
  (port.type & FLAG_SINGLE_OR_LIST) === FLAG_SINGLE_OR_LIST &&
  !isSinglePort(port) &&
  !isListPort(port);
export const isOriginPort = (port: PortData) => (port.type & FLAG_ORIGIN) !== 0;
export const isPatternPort = (port: PortData) => (port.type & FLAG_PATTERN) !== 0;

// Side length of a pattern port's square grid, defaulting to 5x5
export const patternSize = (port: PortData) => {
  const size = Number(port.size);
  return Number.isFinite(size) && size > 0 ? Math.floor(size) : 5;
};

export type WhitelistEntry = { label: string; value: string };

export const whitelistEntries = (port: PortData): WhitelistEntry[] => {
  const whitelist = port.whitelist;
  if (!whitelist) {
    return [];
  }
  if (Array.isArray(whitelist)) {
    return whitelist.map((value) => ({ label: String(value), value: String(value) }));
  }
  return Object.entries(whitelist).map(([label, value]) => ({ label, value: String(value) }));
};

export const hasWhitelist = (port: PortData) => whitelistEntries(port).length > 0;

export const hasPromise = (port: PortData) => !!port.promise && !isStringPort(port) && !isNumberPort(port);

export const promiseLabel = (port: PortData): string => {
  const promise = String(port.promise ?? '');
  return promise ? promise.charAt(0).toUpperCase() + promise.slice(1) : '';
};

export const portTypeLabel = (port: PortData): string => {
  const { type } = port;
  if (type & FLAG_TRIGGER) {
    return 'signal';
  }
  const parts: string[] = [];
  if ((type & FLAG_ANY) === FLAG_ANY) {
    parts.push('any');
  } else {
    if ((type & FLAG_STRING_OR_NUMBER) === FLAG_STRING_OR_NUMBER) {
      parts.push('value');
    } else if (type & FLAG_NUMBER) {
      parts.push('number');
    } else if (type & FLAG_STRING) {
      parts.push('string');
    }
    if ((type & FLAG_ATOM) === FLAG_ATOM) {
      parts.push('atom');
    } else if (type & FLAG_TURF) {
      parts.push('turf');
    } else if (type & FLAG_OBJ) {
      parts.push('obj');
    } else if (type & FLAG_MOB) {
      parts.push('mob');
    }
    if (type & FLAG_PATTERN) {
      parts.push('pattern');
    }
    if (type & FLAG_ORIGIN) {
      parts.push('origin');
    }
  }

  let label = parts.length ? parts.join(' | ') : 'any';

  // Single/list qualifier: list ports append "| list", either ports append "(s)",
  // single ports show nothing. ANY ports are left unqualified.
  if ((type & FLAG_ANY) !== FLAG_ANY) {
    if (isListPort(port)) {
      label += ' | list';
    } else if (isSingleOrListPort(port)) {
      label += '(s)';
    }
  }

  return label;
};

export const portsOf = (node: NodeData, dir: PortDir): PortData[] =>
  (dir === 'in' ? node.inputs : node.outputs) ?? [];

export const extendablePortGroups = (node: NodeData): Record<string, ExtendablePortGroup> => {
  const groups = node.extendable_ports as unknown;
  if (!groups) {
    return {};
  }
  if (Array.isArray(groups)) {
    return {};
  }
  return groups as Record<string, ExtendablePortGroup>;
};

// Returns the id_prefix of the extendable group a port belongs to, or null
export const portGroupOf = (node: NodeData, portId: string): string | null => {
  const groups = extendablePortGroups(node);
  for (const prefix of Object.keys(groups)) {
    if (portId.startsWith(prefix) && /^\d+$/.test(portId.slice(prefix.length))) {
      return prefix;
    }
  }
  return null;
};

export const hiddenPortIds = (node: NodeData, group: string, count: number): Set<string> => {
  const hidden = new Set<string>();
  for (const port of [...portsOf(node, 'in'), ...portsOf(node, 'out')]) {
    if (portGroupOf(node, port.id) !== group) {
      continue;
    }
    const index = Number(port.id.slice(group.length));
    if (index >= count) {
      hidden.add(port.id);
    }
  }
  return hidden;
};

export const isPortVisible = (node: NodeData, portId: string, portCounts: Record<string, number>) => {
  const group = portGroupOf(node, portId);
  if (group === null) {
    return true;
  }
  const count = portCounts[group];
  if (count === undefined) {
    return true;
  }
  return Number(portId.slice(group.length)) < count;
};

export const findPort = (node: NodeData, dir: PortDir, id: string) =>
  portsOf(node, dir).find((port) => port.id === id);

// Identifies one port on one node
export type PortHandle = { nodeId: string; dir: PortDir; port: PortData };

// Uses direction in case of redundancy
export const portSlot = (dir: PortDir, id: string) => `${dir}:${id}`;

export const samePort = (a: PortHandle, b: PortHandle) =>
  a.nodeId === b.nodeId && a.dir === b.dir && a.port.id === b.port.id;

export const canLink = (a: PortHandle, b: PortHandle): boolean => {
  if (a.dir === b.dir || a.nodeId === b.nodeId) {
    return false;
  }
  const [out, inp] = a.dir === 'out' ? [a, b] : [b, a];
  return validLink(out.port, inp.port);
};
