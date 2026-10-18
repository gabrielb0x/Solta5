# func_0x0b854

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000b854) | `0x0000b854` |
| code size | 10 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- (none)

## Callers (callers / xrefs)

- `func_0x123c0` (bl @0x000123c4)


## Disassembly

```asm
  0b854:  mov.w r1, #0x10000                
  0b858:  str.w r1, [r0, #0x108]            
  0b85c:  bx lr                             
```
