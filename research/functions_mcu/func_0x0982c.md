# func_0x0982c

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000982c) | `0x0000982c` |
| code size | 24 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x09842 (b, outside function list)

## Callers (callers / xrefs)

- `func_0x0b09a` (bl @0x0000b0ee)
- `func_0x0b302` (bl @0x0000b3a4)
- `func_0x0b384` (bl @0x0000b3a4)


## Disassembly

```asm
  0982c:  cbz r1, #0x9838                   
  0982e:  ldrh r2, [r0]                     
  09830:  orr r2, r2, #1                    
  09834:  strh r2, [r0]                     
  09836:  b #0x9842                         -> 0x09842 (outside function list)
  09838:  ldrh r2, [r0]                     
  0983a:  movw r3, #0xfffe                  
  0983e:  ands r2, r3                       
  09840:  strh r2, [r0]                     
  09842:  bx lr                             
```
