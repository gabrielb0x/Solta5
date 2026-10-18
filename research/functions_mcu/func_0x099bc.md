# func_0x099bc

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x0800099bc) | `0x000099bc` |
| code size | 18 B |
| region | code B (FLASH-OTA: 0x06230/0x06304) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x099ca (b, outside function list)

## Callers (callers / xrefs)

- `func_0x0b4ce` (bl @0x0000b4f2)


## Disassembly

```asm
  099bc:  cbz r2, #0x99c4                   
  099be:  orr r1, r1, #1                    
  099c2:  b #0x99ca                         -> 0x099ca (outside function list)
  099c4:  movw r3, #0xfffe                  
  099c8:  ands r1, r3                       
  099ca:  strh r1, [r0, #0x10]              
  099cc:  bx lr                             
```
