# func_0x07c24

| | |
|---|---|
| offset in file | `0x07c24` |
| vaddr (base 0x01800000) | `0x01807c24` |
 | code size | 10 B |
| region | flash driver / OTA code (PLAIN) |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- (none)

## Calls (callees)

- 0x01807bd0 (bl, outside function list)

## Callers (callers / xrefs)

- (not found in open regions)

## Disassembly

```asm
  01807c24:  push {lr}                         
  01807c26:  bl #0x1807bd0                     -> 0x07bd0 (outside function list)
  01807c2a:  movs r0, #0                       
  01807c2c:  pop {pc}                          
```
