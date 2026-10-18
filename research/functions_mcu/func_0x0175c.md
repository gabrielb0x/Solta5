# func_0x0175c

| | |
|---|---|
| offset = vaddr (base 0x0; mirror 0x08000175c) | `0x0000175c` |
| code size | 42 B |
| region | code A |

## Strings (referenced via literal pools / movw+movt)

- (none)

## Literals and addresses

- 0x20000b82 — RAM (r1)

## Calls (callees)

- `func_0x01670` (0x00001670, bl)
- 0x0177a (b, outside function list)
- `func_0x01858` (0x00001858, bl)
- `func_0x018fc` (0x000018fc, bl)
- `func_0x01940` (0x00001940, bl)

## Callers (callers / xrefs)

- `func_0x03034` (bl @0x00003050)
- `func_0x0c20c` (bl @0x0000c242)
- `func_0x0c20c` (bl @0x0000c276)


## Disassembly

```asm
  0175c:  push {r4, lr}                     
  0175e:  bl #0x1940                        -> func_0x01940
  01762:  movs r4, #0                       
  01764:  b #0x177a                         -> 0x0177a (outside function list)
  01766:  mov r0, r4                        
  01768:  bl #0x1858                        -> func_0x01858
  0176c:  bl #0x1670                        -> func_0x01670
  01770:  mov r0, r4                        
  01772:  bl #0x18fc                        -> func_0x018fc
  01776:  adds r0, r4, #1                   
  01778:  uxtb r4, r0                       
  0177a:  cmp r4, #2                        
  0177c:  blt #0x1766                       
  0177e:  movs r0, #1                       
  01780:  ldr r1, [pc, #4]                  -> RAM
  01782:  strb r0, [r1]                     
  01784:  pop {r4, pc}                      
  ; --- literal pool @0x01788 (1 words) - OUTSIDE function bounds ---
  01788:  .word 0x20000b82  ; RAM
```
