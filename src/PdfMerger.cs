// Minimal PDF merger: reads unencrypted PDFs (classic or compressed cross-reference data, with or without object
// streams) and writes one PDF holding all their pages. Compiled on demand by Pdf.ps1 (Add-Type), so the app still
// needs nothing but Windows PowerShell 5.1. Written for C# 5 (the compiler behind Windows PowerShell 5.1).
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Text;

namespace ConsultaCatastro
{
    internal sealed class PdfRef
    {
        public int Num;
        public bool Absolute;
        public PdfRef(int num, bool absolute) { Num = num; Absolute = absolute; }
    }

    internal sealed class PdfToken
    {
        public string Text;
        public PdfToken(string text) { Text = text; }
    }

    internal sealed class PdfDict
    {
        public List<string> Keys = new List<string>();
        public Dictionary<string, object> Map = new Dictionary<string, object>();

        public void Set(string key, object value)
        {
            if (!Map.ContainsKey(key)) Keys.Add(key);
            Map[key] = value;
        }

        public object Get(string key)
        {
            object value;
            return Map.TryGetValue(key, out value) ? value : null;
        }

        public bool Has(string key) { return Map.ContainsKey(key); }

        public void Remove(string key)
        {
            if (Map.Remove(key)) Keys.Remove(key);
        }

        public PdfDict Copy()
        {
            PdfDict copy = new PdfDict();
            foreach (string key in Keys) copy.Set(key, Map[key]);
            return copy;
        }
    }

    internal sealed class PdfObject
    {
        public object Value;
        public byte[] Stream;
    }

    internal sealed class PdfParser
    {
        private readonly byte[] d;
        public int Pos;

        public PdfParser(byte[] data, long pos) { d = data; Pos = (int)pos; }

        private static bool IsWs(byte b) { return b == 0 || b == 9 || b == 10 || b == 12 || b == 13 || b == 32; }

        private static bool IsDelim(byte b)
        {
            return b == '(' || b == ')' || b == '<' || b == '>' || b == '[' || b == ']' || b == '{' || b == '}' || b == '/' || b == '%';
        }

        public void SkipWs()
        {
            while (Pos < d.Length)
            {
                byte b = d[Pos];
                if (IsWs(b)) Pos++;
                else if (b == '%') { while (Pos < d.Length && d[Pos] != 10 && d[Pos] != 13) Pos++; }
                else break;
            }
        }

        public string ReadRegular()
        {
            int start = Pos;
            while (Pos < d.Length && !IsWs(d[Pos]) && !IsDelim(d[Pos])) Pos++;
            return Encoding.GetEncoding("iso-8859-1").GetString(d, start, Pos - start);
        }

        private static bool IsInt(string s)
        {
            if (s.Length == 0) return false;
            foreach (char c in s) if (c < '0' || c > '9') return false;
            return true;
        }

        public object ParseValue()
        {
            SkipWs();
            if (Pos >= d.Length) throw new InvalidDataException("Unexpected end of PDF data.");
            byte b = d[Pos];
            if (b == '<')
            {
                if (Pos + 1 < d.Length && d[Pos + 1] == '<') return ParseDict();
                return ParseDelimited((byte)'>');
            }
            if (b == '[')
            {
                Pos++;
                List<object> list = new List<object>();
                while (true)
                {
                    SkipWs();
                    if (Pos >= d.Length) throw new InvalidDataException("Unterminated array.");
                    if (d[Pos] == ']') { Pos++; break; }
                    list.Add(ParseValue());
                }
                return list;
            }
            if (b == '(') return ParseLiteralString();
            if (b == '/') return ParseName();
            string token = ReadRegular();
            if (token.Length == 0) throw new InvalidDataException("Unexpected character in PDF data at " + Pos + ".");
            if (IsInt(token))
            {
                int save = Pos;
                SkipWs();
                string second = ReadRegular();
                if (IsInt(second))
                {
                    SkipWs();
                    if (ReadRegular() == "R") return new PdfRef(int.Parse(token), false);
                }
                Pos = save;
            }
            return new PdfToken(token);
        }

        public PdfDict ParseDict()
        {
            Pos += 2;
            PdfDict dict = new PdfDict();
            while (true)
            {
                SkipWs();
                if (Pos + 1 < d.Length && d[Pos] == '>' && d[Pos + 1] == '>') { Pos += 2; break; }
                if (Pos >= d.Length || d[Pos] != '/') throw new InvalidDataException("Bad dictionary key at " + Pos + ".");
                string key = ParseName().Text;
                dict.Set(key, ParseValue());
            }
            return dict;
        }

        private PdfToken ParseName()
        {
            int start = Pos;
            Pos++;
            while (Pos < d.Length && !IsWs(d[Pos]) && !IsDelim(d[Pos])) Pos++;
            return new PdfToken(Encoding.GetEncoding("iso-8859-1").GetString(d, start, Pos - start));
        }

        private PdfToken ParseDelimited(byte close)
        {
            int start = Pos;
            while (Pos < d.Length && d[Pos] != close) Pos++;
            Pos++;
            return new PdfToken(Encoding.GetEncoding("iso-8859-1").GetString(d, start, Pos - start));
        }

        private PdfToken ParseLiteralString()
        {
            int start = Pos;
            int depth = 0;
            while (Pos < d.Length)
            {
                byte b = d[Pos++];
                if (b == '\\') { Pos++; continue; }
                if (b == '(') depth++;
                else if (b == ')') { depth--; if (depth == 0) break; }
            }
            return new PdfToken(Encoding.GetEncoding("iso-8859-1").GetString(d, start, Pos - start));
        }
    }

    internal sealed class ObjStm
    {
        public byte[] Data;
        public int First;
        public List<int> Nums = new List<int>();
        public List<int> Offsets = new List<int>();
    }

    internal sealed class XEntry
    {
        public int Type;
        public long A;
        public int B;
    }

    internal sealed class PdfDoc
    {
        private static readonly Encoding Latin1 = Encoding.GetEncoding("iso-8859-1");
        private byte[] data;
        private readonly Dictionary<int, XEntry> xref = new Dictionary<int, XEntry>();
        private readonly Dictionary<int, PdfObject> cache = new Dictionary<int, PdfObject>();
        private readonly Dictionary<int, ObjStm> objStms = new Dictionary<int, ObjStm>();
        private PdfDict trailer;

        public static PdfDoc Load(byte[] bytes)
        {
            PdfDoc doc = new PdfDoc();
            doc.data = bytes;
            int sx = LastIndexOf(bytes, "startxref");
            if (sx < 0) throw new InvalidDataException("No startxref found.");
            PdfParser p = new PdfParser(bytes, sx + 9);
            p.SkipWs();
            doc.ReadXrefChain(long.Parse(p.ReadRegular()));
            if (doc.trailer == null) throw new InvalidDataException("No trailer found.");
            if (doc.trailer.Has("/Encrypt")) throw new NotSupportedException("Encrypted PDFs are not supported.");
            return doc;
        }

        private static int LastIndexOf(byte[] haystack, string needle)
        {
            byte[] n = Latin1.GetBytes(needle);
            for (int i = haystack.Length - n.Length; i >= 0; i--)
            {
                bool match = true;
                for (int j = 0; j < n.Length; j++) if (haystack[i + j] != n[j]) { match = false; break; }
                if (match) return i;
            }
            return -1;
        }

        private static int IndexOf(byte[] haystack, string needle, int from)
        {
            byte[] n = Latin1.GetBytes(needle);
            for (int i = from; i <= haystack.Length - n.Length; i++)
            {
                bool match = true;
                for (int j = 0; j < n.Length; j++) if (haystack[i + j] != n[j]) { match = false; break; }
                if (match) return i;
            }
            return -1;
        }

        private bool StartsWith(int pos, string text)
        {
            byte[] t = Latin1.GetBytes(text);
            if (pos + t.Length > data.Length) return false;
            for (int i = 0; i < t.Length; i++) if (data[pos + i] != t[i]) return false;
            return true;
        }

        private void ReadXrefChain(long offset)
        {
            HashSet<long> seen = new HashSet<long>();
            while (seen.Add(offset))
            {
                PdfParser p = new PdfParser(data, offset);
                p.SkipWs();
                PdfDict dict;
                if (StartsWith(p.Pos, "xref"))
                {
                    p.Pos += 4;
                    while (true)
                    {
                        p.SkipWs();
                        string first = p.ReadRegular();
                        if (first == "trailer") break;
                        int start = int.Parse(first);
                        p.SkipWs();
                        int count = int.Parse(p.ReadRegular());
                        for (int i = 0; i < count; i++)
                        {
                            p.SkipWs(); long off = long.Parse(p.ReadRegular());
                            p.SkipWs(); p.ReadRegular();
                            p.SkipWs(); string flag = p.ReadRegular();
                            if (flag == "n" && !xref.ContainsKey(start + i)) xref[start + i] = new XEntry { Type = 1, A = off };
                        }
                    }
                    dict = (PdfDict)p.ParseValue();
                    if (dict.Has("/XRefStm")) ReadXrefStream(ToLong(dict.Get("/XRefStm")), false);
                }
                else
                {
                    dict = ReadXrefStream(offset, true);
                }
                if (trailer == null) trailer = dict;
                object prev = dict.Get("/Prev");
                if (prev == null) break;
                offset = ToLong(prev);
            }
        }

        private PdfDict ReadXrefStream(long offset, bool returnDict)
        {
            PdfObject obj = ParseObjectAt(offset);
            PdfDict dict = (PdfDict)obj.Value;
            byte[] table = DecodeStream(dict, obj.Stream);
            List<object> w = (List<object>)dict.Get("/W");
            int w0 = (int)ToLong(w[0]), w1 = (int)ToLong(w[1]), w2 = (int)ToLong(w[2]);
            List<long> index = new List<long>();
            List<object> indexList = dict.Get("/Index") as List<object>;
            if (indexList != null) foreach (object o in indexList) index.Add(ToLong(o)); else { index.Add(0); index.Add(ToLong(dict.Get("/Size"))); }
            int pos = 0;
            for (int s = 0; s + 1 < index.Count; s += 2)
            {
                for (long i = 0; i < index[s + 1]; i++)
                {
                    long type = w0 == 0 ? 1 : ReadBig(table, pos, w0);
                    long f2 = ReadBig(table, pos + w0, w1);
                    long f3 = w2 == 0 ? 0 : ReadBig(table, pos + w0 + w1, w2);
                    pos += w0 + w1 + w2;
                    int num = (int)(index[s] + i);
                    if (xref.ContainsKey(num)) continue;
                    if (type == 1) xref[num] = new XEntry { Type = 1, A = f2 };
                    else if (type == 2) xref[num] = new XEntry { Type = 2, A = f2, B = (int)f3 };
                }
            }
            return dict;
        }

        private static long ReadBig(byte[] b, int pos, int width)
        {
            long v = 0;
            for (int i = 0; i < width; i++) v = (v << 8) | b[pos + i];
            return v;
        }

        private static long ToLong(object o)
        {
            PdfToken t = o as PdfToken;
            if (t == null) throw new InvalidDataException("Number expected.");
            return (long)double.Parse(t.Text, System.Globalization.CultureInfo.InvariantCulture);
        }

        private PdfObject ParseObjectAt(long offset)
        {
            PdfParser p = new PdfParser(data, offset);
            p.SkipWs(); p.ReadRegular();
            p.SkipWs(); p.ReadRegular();
            p.SkipWs();
            if (p.ReadRegular() != "obj") throw new InvalidDataException("Object header expected at " + offset + ".");
            PdfObject obj = new PdfObject();
            obj.Value = p.ParseValue();
            p.SkipWs();
            if (StartsWith(p.Pos, "stream"))
            {
                PdfDict dict = (PdfDict)obj.Value;
                int pos = p.Pos + 6;
                if (data[pos] == 13 && data[pos + 1] == 10) pos += 2;
                else if (data[pos] == 10 || data[pos] == 13) pos += 1;
                long length = -1;
                object lengthValue = dict.Get("/Length");
                PdfRef lengthRef = lengthValue as PdfRef;
                if (lengthRef != null) lengthValue = GetObject(lengthRef.Num).Value;
                if (lengthValue != null) length = ToLong(lengthValue);
                if (length < 0 || pos + length > data.Length || !StartsWithAfterWs(pos + (int)length, "endstream"))
                {
                    int end = IndexOf(data, "endstream", pos);
                    if (end < 0) throw new InvalidDataException("endstream not found.");
                    length = end - pos;
                    if (length > 0 && data[pos + length - 1] == 10) length--;
                    if (length > 0 && data[pos + length - 1] == 13) length--;
                }
                obj.Stream = new byte[length];
                Array.Copy(data, pos, obj.Stream, 0, length);
            }
            return obj;
        }

        private bool StartsWithAfterWs(int pos, string text)
        {
            while (pos < data.Length && (data[pos] == 10 || data[pos] == 13 || data[pos] == 32)) pos++;
            return StartsWith(pos, text);
        }

        public PdfObject GetObject(int num)
        {
            PdfObject obj;
            if (cache.TryGetValue(num, out obj)) return obj;
            XEntry entry;
            if (!xref.TryGetValue(num, out entry)) throw new InvalidDataException("Object " + num + " is not in the file.");
            if (entry.Type == 1) obj = ParseObjectAt(entry.A);
            else
            {
                ObjStm container = GetObjStm((int)entry.A);
                int index = entry.B;
                if (index >= container.Nums.Count || container.Nums[index] != num) index = container.Nums.IndexOf(num);
                if (index < 0) throw new InvalidDataException("Object " + num + " is not in its object stream.");
                PdfParser p = new PdfParser(container.Data, container.First + container.Offsets[index]);
                obj = new PdfObject();
                obj.Value = p.ParseValue();
            }
            cache[num] = obj;
            return obj;
        }

        private ObjStm GetObjStm(int num)
        {
            ObjStm container;
            if (objStms.TryGetValue(num, out container)) return container;
            PdfObject obj = GetObject(num);
            PdfDict dict = (PdfDict)obj.Value;
            container = new ObjStm();
            container.Data = DecodeStream(dict, obj.Stream);
            container.First = (int)ToLong(dict.Get("/First"));
            int n = (int)ToLong(dict.Get("/N"));
            PdfParser p = new PdfParser(container.Data, 0);
            for (int i = 0; i < n; i++)
            {
                p.SkipWs(); container.Nums.Add(int.Parse(p.ReadRegular()));
                p.SkipWs(); container.Offsets.Add(int.Parse(p.ReadRegular()));
            }
            objStms[num] = container;
            return container;
        }

        public object Deref(object value)
        {
            PdfRef r = value as PdfRef;
            return r == null ? value : GetObject(r.Num).Value;
        }

        public byte[] DecodeStream(PdfDict dict, byte[] raw)
        {
            object filter = Deref(dict.Get("/Filter"));
            if (filter == null) return raw;
            List<object> filters = filter as List<object>;
            if (filters == null) { filters = new List<object>(); filters.Add(filter); }
            object parms = Deref(dict.Get("/DecodeParms"));
            List<object> parmList = parms as List<object>;
            byte[] result = raw;
            for (int i = 0; i < filters.Count; i++)
            {
                string name = ((PdfToken)Deref(filters[i])).Text;
                if (name != "/FlateDecode" && name != "/Fl") throw new NotSupportedException("Unsupported stream filter " + name + ".");
                result = Inflate(result);
                PdfDict p = (parmList != null ? Deref(parmList[i]) : parms) as PdfDict;
                if (p != null) result = Unpredict(result, p);
            }
            return result;
        }

        private static byte[] Inflate(byte[] zlib)
        {
            using (MemoryStream input = new MemoryStream(zlib, 2, zlib.Length - 2))
            using (DeflateStream deflate = new DeflateStream(input, CompressionMode.Decompress))
            using (MemoryStream output = new MemoryStream())
            {
                deflate.CopyTo(output);
                return output.ToArray();
            }
        }

        private byte[] Unpredict(byte[] data, PdfDict parms)
        {
            object predictorValue = Deref(parms.Get("/Predictor"));
            int predictor = predictorValue == null ? 1 : (int)ToLong(predictorValue);
            if (predictor < 10) return data;
            object columnsValue = Deref(parms.Get("/Columns"));
            object colorsValue = Deref(parms.Get("/Colors"));
            object bitsValue = Deref(parms.Get("/BitsPerComponent"));
            int columns = columnsValue == null ? 1 : (int)ToLong(columnsValue);
            int colors = colorsValue == null ? 1 : (int)ToLong(colorsValue);
            int bits = bitsValue == null ? 8 : (int)ToLong(bitsValue);
            int bpp = Math.Max(1, (colors * bits + 7) / 8);
            int rowBytes = (columns * colors * bits + 7) / 8;
            int rows = data.Length / (rowBytes + 1);
            byte[] output = new byte[rows * rowBytes];
            byte[] previous = new byte[rowBytes];
            byte[] current = new byte[rowBytes];
            for (int r = 0; r < rows; r++)
            {
                int filterType = data[r * (rowBytes + 1)];
                Array.Copy(data, r * (rowBytes + 1) + 1, current, 0, rowBytes);
                for (int i = 0; i < rowBytes; i++)
                {
                    int left = i >= bpp ? current[i - bpp] : 0;
                    int up = previous[i];
                    int upLeft = i >= bpp ? previous[i - bpp] : 0;
                    int add;
                    switch (filterType)
                    {
                        case 1: add = left; break;
                        case 2: add = up; break;
                        case 3: add = (left + up) / 2; break;
                        case 4:
                            int pa = Math.Abs(up - upLeft), pb = Math.Abs(left - upLeft), pc = Math.Abs(left + up - 2 * upLeft);
                            add = (pa <= pb && pa <= pc) ? left : (pb <= pc ? up : upLeft);
                            break;
                        default: add = 0; break;
                    }
                    current[i] = (byte)(current[i] + add);
                }
                Array.Copy(current, 0, output, r * rowBytes, rowBytes);
                byte[] swap = previous; previous = current; current = swap;
            }
            return output;
        }

        public List<PdfDict> GetPages()
        {
            PdfDict root = Deref(trailer.Get("/Root")) as PdfDict;
            if (root == null) throw new InvalidDataException("No document catalog.");
            List<PdfDict> pages = new List<PdfDict>();
            Walk(root.Get("/Pages"), new Dictionary<string, object>(), pages, 0);
            return pages;
        }

        private static readonly string[] Inheritable = { "/Resources", "/MediaBox", "/CropBox", "/Rotate" };

        private void Walk(object node, Dictionary<string, object> inherited, List<PdfDict> pages, int depth)
        {
            if (depth > 64) throw new InvalidDataException("Page tree is too deep.");
            PdfDict dict = Deref(node) as PdfDict;
            if (dict == null) return;
            Dictionary<string, object> inherit = new Dictionary<string, object>(inherited);
            foreach (string key in Inheritable) if (dict.Has(key)) inherit[key] = dict.Get(key);
            List<object> kids = Deref(dict.Get("/Kids")) as List<object>;
            if (kids != null)
            {
                foreach (object kid in kids) Walk(kid, inherit, pages, depth + 1);
                return;
            }
            PdfDict page = dict.Copy();
            foreach (KeyValuePair<string, object> pair in inherit) if (!page.Has(pair.Key)) page.Set(pair.Key, pair.Value);
            pages.Add(page);
        }
    }

    public sealed class PdfMergeResult
    {
        public byte[] Bytes;
        public int Pages;
    }

    public static class PdfMerger
    {
        private static readonly Encoding Latin1 = Encoding.GetEncoding("iso-8859-1");
        private static readonly string[] DroppedPageKeys = { "/Parent", "/Annots", "/StructParents", "/B", "/Thumb", "/PieceInfo", "/AA" };

        /// <summary>Merges the documents, in order, into one PDF.</summary>
        public static PdfMergeResult Merge(IList<byte[]> inputs)
        {
            Dictionary<int, byte[]> bodies = new Dictionary<int, byte[]>();
            List<int> pageNums = new List<int>();
            int next = 3;
            foreach (byte[] input in inputs)
            {
                PdfDoc doc = PdfDoc.Load(input);
                Dictionary<int, int> map = new Dictionary<int, int>();
                Queue<int> queue = new Queue<int>();
                Func<PdfRef, int> remap = delegate(PdfRef r)
                {
                    if (r.Absolute) return r.Num;
                    int n;
                    if (!map.TryGetValue(r.Num, out n)) { n = next++; map[r.Num] = n; queue.Enqueue(r.Num); }
                    return n;
                };
                foreach (PdfDict page in doc.GetPages())
                {
                    foreach (string key in DroppedPageKeys) page.Remove(key);
                    page.Set("/Type", new PdfToken("/Page"));
                    page.Set("/Parent", new PdfRef(2, true));
                    int pageNum = next++;
                    pageNums.Add(pageNum);
                    StringBuilder sb = new StringBuilder();
                    Write(sb, page, remap);
                    bodies[pageNum] = Latin1.GetBytes(sb.ToString());
                }
                while (queue.Count > 0)
                {
                    int old = queue.Dequeue();
                    bodies[map[old]] = SerializeObject(doc.GetObject(old), remap);
                }
            }
            StringBuilder kids = new StringBuilder();
            foreach (int n in pageNums) kids.Append(n).Append(" 0 R ");
            bodies[1] = Latin1.GetBytes("<< /Type /Catalog /Pages 2 0 R >>");
            bodies[2] = Latin1.GetBytes("<< /Type /Pages /Count " + pageNums.Count + " /Kids [ " + kids + "] >>");
            PdfMergeResult result = new PdfMergeResult();
            result.Bytes = Assemble(bodies, next - 1);
            result.Pages = pageNums.Count;
            return result;
        }

        private static byte[] SerializeObject(PdfObject obj, Func<PdfRef, int> remap)
        {
            StringBuilder sb = new StringBuilder();
            if (obj.Stream == null)
            {
                Write(sb, obj.Value, remap);
                return Latin1.GetBytes(sb.ToString());
            }
            PdfDict dict = ((PdfDict)obj.Value).Copy();
            dict.Set("/Length", new PdfToken(obj.Stream.Length.ToString()));
            Write(sb, dict, remap);
            using (MemoryStream ms = new MemoryStream())
            {
                byte[] head = Latin1.GetBytes(sb + "\nstream\n");
                ms.Write(head, 0, head.Length);
                ms.Write(obj.Stream, 0, obj.Stream.Length);
                byte[] tail = Latin1.GetBytes("\nendstream");
                ms.Write(tail, 0, tail.Length);
                return ms.ToArray();
            }
        }

        private static void Write(StringBuilder sb, object value, Func<PdfRef, int> remap)
        {
            PdfRef r = value as PdfRef;
            if (r != null) { sb.Append(remap(r)).Append(" 0 R"); return; }
            PdfToken t = value as PdfToken;
            if (t != null) { sb.Append(t.Text); return; }
            PdfDict d = value as PdfDict;
            if (d != null)
            {
                sb.Append("<< ");
                foreach (string key in d.Keys) { sb.Append(key).Append(' '); Write(sb, d.Map[key], remap); sb.Append(' '); }
                sb.Append(">>");
                return;
            }
            List<object> list = value as List<object>;
            if (list != null)
            {
                sb.Append("[ ");
                foreach (object item in list) { Write(sb, item, remap); sb.Append(' '); }
                sb.Append(']');
                return;
            }
            throw new InvalidDataException("Cannot write a PDF value.");
        }

        private static byte[] Assemble(Dictionary<int, byte[]> bodies, int lastNum)
        {
            using (MemoryStream ms = new MemoryStream())
            {
                byte[] header = new byte[] { (byte)'%', (byte)'P', (byte)'D', (byte)'F', (byte)'-', (byte)'1', (byte)'.', (byte)'7', 10, (byte)'%', 0xE2, 0xE3, 0xCF, 0xD3, 10 };
                ms.Write(header, 0, header.Length);
                long[] offsets = new long[lastNum + 1];
                for (int n = 1; n <= lastNum; n++)
                {
                    offsets[n] = ms.Position;
                    byte[] open = Latin1.GetBytes(n + " 0 obj\n");
                    ms.Write(open, 0, open.Length);
                    ms.Write(bodies[n], 0, bodies[n].Length);
                    byte[] close = Latin1.GetBytes("\nendobj\n");
                    ms.Write(close, 0, close.Length);
                }
                long xrefOffset = ms.Position;
                StringBuilder xref = new StringBuilder();
                xref.Append("xref\n0 ").Append(lastNum + 1).Append("\n0000000000 65535 f \n");
                for (int n = 1; n <= lastNum; n++) xref.Append(offsets[n].ToString("D10")).Append(" 00000 n \n");
                xref.Append("trailer\n<< /Size ").Append(lastNum + 1).Append(" /Root 1 0 R >>\nstartxref\n").Append(xrefOffset).Append("\n%%EOF\n");
                byte[] tail = Latin1.GetBytes(xref.ToString());
                ms.Write(tail, 0, tail.Length);
                return ms.ToArray();
            }
        }
    }
}
