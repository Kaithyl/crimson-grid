// Snippet from lz-string
// https://github.com/pieroxy/lz-string
// Copyright (c) 2013 pieroxy
// Licensed under the MIT License.
// https://github.com/pieroxy/lz-string/blob/master/LICENSE

// This is to avoid adding a new dependency and altering ss13's lockfile

const keyStrUriSafe =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+-$";

const getBaseValue = (() => {
  const base = {};
  for (let i = 0; i < keyStrUriSafe.length; i++) {
    base[keyStrUriSafe[i]] = i;
  }
  return (char) => base[char];
})();

export function compressToEncodedURIComponent(input) {
  if (input == null) return "";

  return _compress(input, 6, a => keyStrUriSafe.charAt(a));
}

export function decompressFromEncodedURIComponent(input) {
  if (input == null) return "";

  if (input === "") return null;

  input = input.replace(/ /g, "+");

  return _decompress(
    input.length,
    32,
    index => getBaseValue(input.charAt(index))
  );
}

function _compress(uncompressed, bitsPerChar, getCharFromInt) {
  if (uncompressed == null) return "";

  let i, value;
  const context_dictionary = {};
  const context_dictionaryToCreate = {};
  let context_c = "";
  let context_wc = "";
  let context_w = "";
  let context_enlargeIn = 2;
  let context_dictSize = 3;
  let context_numBits = 2;
  const context_data = [];
  let context_data_val = 0;
  let context_data_position = 0;

  const writeBit = bit => {
    context_data_val = (context_data_val << 1) | bit;

    if (context_data_position === bitsPerChar - 1) {
      context_data_position = 0;
      context_data.push(getCharFromInt(context_data_val));
      context_data_val = 0;
    } else {
      context_data_position++;
    }
  };

  const writeBits = (numBits, val) => {
    for (let j = 0; j < numBits; j++) {
      writeBit(val & 1);
      val >>= 1;
    }
  };

  for (let ii = 0; ii < uncompressed.length; ii++) {
    context_c = uncompressed.charAt(ii);

    if (!Object.prototype.hasOwnProperty.call(context_dictionary, context_c)) {
      context_dictionary[context_c] = context_dictSize++;
      context_dictionaryToCreate[context_c] = true;
    }

    context_wc = context_w + context_c;

    if (Object.prototype.hasOwnProperty.call(context_dictionary, context_wc)) {
      context_w = context_wc;
    } else {
      if (Object.prototype.hasOwnProperty.call(context_dictionaryToCreate, context_w)) {
        value = context_w.charCodeAt(0);

        if (value < 256) {
          writeBits(context_numBits, 0);
          writeBits(8, value);
        } else {
          writeBits(context_numBits, 1);
          writeBits(16, value);
        }

        context_enlargeIn--;

        if (context_enlargeIn === 0) {
          context_enlargeIn = Math.pow(2, context_numBits);
          context_numBits++;
        }

        delete context_dictionaryToCreate[context_w];
      } else {
        writeBits(context_numBits, context_dictionary[context_w]);
      }

      context_enlargeIn--;

      if (context_enlargeIn === 0) {
        context_enlargeIn = Math.pow(2, context_numBits);
        context_numBits++;
      }

      context_dictionary[context_wc] = context_dictSize++;
      context_w = String(context_c);
    }
  }

  if (context_w !== "") {
    if (Object.prototype.hasOwnProperty.call(context_dictionaryToCreate, context_w)) {
      value = context_w.charCodeAt(0);

      if (value < 256) {
        writeBits(context_numBits, 0);
        writeBits(8, value);
      } else {
        writeBits(context_numBits, 1);
        writeBits(16, value);
      }

      context_enlargeIn--;

      if (context_enlargeIn === 0) {
        context_enlargeIn = Math.pow(2, context_numBits);
        context_numBits++;
      }

      delete context_dictionaryToCreate[context_w];
    } else {
      writeBits(context_numBits, context_dictionary[context_w]);
    }

    context_enlargeIn--;

    if (context_enlargeIn === 0) {
      context_enlargeIn = Math.pow(2, context_numBits);
      context_numBits++;
    }
  }

  writeBits(context_numBits, 2);

  while (true) {
    context_data_val <<= 1;

    if (context_data_position === bitsPerChar - 1) {
      context_data.push(getCharFromInt(context_data_val));
      break;
    }

    context_data_position++;
  }

  return context_data.join("");
}

function _decompress(length, resetValue, getNextValue) {
  const dictionary = [0, 1, 2];
  let enlargeIn = 4;
  let dictSize = 4;
  let numBits = 3;
  let entry = "";
  const result = [];
  let w;
  let bits, resb, maxpower, power;
  let c;
  const data = {
    val: getNextValue(0),
    position: resetValue,
    index: 1
  };

  const readBits = n => {
    let bits = 0;
    let maxpower = Math.pow(2, n);
    let power = 1;

    while (power !== maxpower) {
      resb = data.val & data.position;
      data.position >>= 1;

      if (data.position === 0) {
        data.position = resetValue;
        data.val = getNextValue(data.index++);
      }

      bits |= (resb > 0 ? 1 : 0) * power;
      power <<= 1;
    }

    return bits;
  };

  switch (readBits(2)) {
    case 0:
      c = String.fromCharCode(readBits(8));
      break;
    case 1:
      c = String.fromCharCode(readBits(16));
      break;
    case 2:
      return "";
    default:
      return null;
  }

  dictionary[3] = c;
  w = c;
  result.push(c);

  while (true) {
    if (data.index > length) return "";

    let cc = readBits(numBits);

    switch (cc) {
      case 0:
        dictionary[dictSize++] = String.fromCharCode(readBits(8));
        cc = dictSize - 1;
        enlargeIn--;
        break;
      case 1:
        dictionary[dictSize++] = String.fromCharCode(readBits(16));
        cc = dictSize - 1;
        enlargeIn--;
        break;
      case 2:
        return result.join("");
    }

    if (enlargeIn === 0) {
      enlargeIn = Math.pow(2, numBits);
      numBits++;
    }

    if (dictionary[cc] !== undefined) {
      entry = dictionary[cc];
    } else if (cc === dictSize) {
      entry = w + w.charAt(0);
    } else {
      return null;
    }

    result.push(entry);

    dictionary[dictSize++] = w + entry.charAt(0);
    enlargeIn--;

    w = entry;

    if (enlargeIn === 0) {
      enlargeIn = Math.pow(2, numBits);
      numBits++;
    }
  }
}

