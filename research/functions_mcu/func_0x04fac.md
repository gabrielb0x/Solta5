# func_0x04fac

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x080004fac) | `0x00004fac` |
| code size | 8 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x04fb8 (b, outside function list)

## Callers (callers / xrefs)

- `func_0x01670` (bl @0x000016b6)
- `func_0x03222` (bl @0x00003266)


## Disassembly

```asm
  04fac:  push {r4, lr}                     
  04fae:  cbz r3, #0x4fb4                   
  04fb0:  str r0, [r2, #0x10]               
  04fb2:  b #0x4fb8                         -> 0x04fb8 (outside function list)
```
