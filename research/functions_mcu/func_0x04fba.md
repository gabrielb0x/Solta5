# func_0x04fba

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080004fba) | `0x00004fba` |
| code size | 4 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x12b50` (bl @0x00012bf8)
- `func_0x12d90` (bl @0x00012e38)


## Disassembly

```asm
  04fba:  str r1, [r0, #4]                  
  04fbc:  bx lr                             
```
